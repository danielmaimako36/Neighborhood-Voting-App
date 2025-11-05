(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-voting-closed (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-invalid-vote (err u106))
(define-constant err-proposal-active (err u107))
(define-constant err-invalid-delegate (err u108))
(define-constant err-self-delegation (err u109))
(define-constant err-not-delegate (err u110))

(define-constant err-insufficient-reputation (err u111))
(define-constant base-reputation u100)
(define-constant max-reputation u1000)
(define-constant participation-bonus u25)
(define-constant proposal-creation-bonus u50)

(define-constant category-infrastructure "infrastructure")
(define-constant category-safety "safety")
(define-constant category-events "events")
(define-constant category-budget "budget")
(define-constant category-environmental "environmental")

(define-constant err-milestone-not-found (err u112))
(define-constant err-proposal-not-approved (err u113))
(define-constant err-milestone-already-complete (err u114))
(define-constant err-max-milestones-reached (err u115))

(define-constant err-invalid-pledge (err u116))
(define-constant err-funding-goal-not-met (err u117))
(define-constant err-cannot-refund (err u118))
(define-constant min-pledge u100000)

(define-data-var next-proposal-id uint u1)
(define-data-var registration-fee uint u1000000)

(define-map residents principal 
  {
    registered: bool,
    registration-block: uint,
    address: (string-ascii 100)
  }
)

(define-map proposals uint
  {
    title: (string-ascii 200),
    description: (string-ascii 500),
    creator: principal,
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voters: uint,
    active: bool
  }
)

(define-map votes {proposal-id: uint, voter: principal}
  {
    vote: bool,
    block-height: uint
  }
)

(define-map proposal-voters uint (list 200 principal))

(define-read-only (get-resident (resident principal))
  (map-get? residents resident)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-current-proposal-id)
  (var-get next-proposal-id)
)

(define-read-only (get-registration-fee)
  (var-get registration-fee)
)

(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and 
      (get active proposal)
      (>= stacks-block-height (get start-block proposal))
      (<= stacks-block-height (get end-block proposal))
    )
    false
  )
)

(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      total-voters: (get total-voters proposal),
      winner: (if (> (get yes-votes proposal) (get no-votes proposal)) "YES" "NO")
    })
    (err err-proposal-not-found)
  )
)

(define-read-only (get-all-proposals)
  (let ((current-id (var-get next-proposal-id)))
    (map get-proposal-summary (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10))
  )
)

(define-read-only (get-proposal-summary (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (some {
      id: proposal-id,
      title: (get title proposal),
      creator: (get creator proposal),
      end-block: (get end-block proposal),
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      active: (get active proposal)
    })
    none
  )
)

(define-public (register-resident (address (string-ascii 100)))
  (let ((existing-resident (map-get? residents tx-sender)))
    (if (is-some existing-resident)
      err-already-registered
      (begin
        (try! (stx-transfer? (var-get registration-fee) tx-sender contract-owner))
        (map-set residents tx-sender {
          registered: true,
          registration-block: stacks-block-height,
          address: address
        })
        (ok true)
      )
    )
  )
)

(define-public (create-proposal 
  (title (string-ascii 200))
  (description (string-ascii 500))
  (duration-blocks uint)
)
  (let (
    (proposal-id (var-get next-proposal-id))
    (resident (map-get? residents tx-sender))
  )
    (asserts! (is-some resident) err-not-registered)
    (asserts! (get registered (unwrap-panic resident)) err-not-registered)
    
    (map-set proposals proposal-id {
      title: title,
      description: description,
      creator: tx-sender,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height duration-blocks),
      yes-votes: u0,
      no-votes: u0,
      total-voters: u0,
      active: true
    })
    
    (map-set proposal-voters proposal-id (list))
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote (proposal-id uint) (vote-yes bool))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    (resident (unwrap! (map-get? residents tx-sender) err-not-registered))
    (existing-vote (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
  )
    (asserts! (get registered resident) err-not-registered)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-voting-active proposal-id) err-voting-closed)
    
    (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
      vote: vote-yes,
      block-height: stacks-block-height
    })
    
    (let (
      (current-voters (default-to (list) (map-get? proposal-voters proposal-id)))
      (new-voters (unwrap! (as-max-len? (append current-voters tx-sender) u200) err-invalid-vote))
    )
      (map-set proposal-voters proposal-id new-voters)
      
      (if vote-yes
        (map-set proposals proposal-id (merge proposal {
          yes-votes: (+ (get yes-votes proposal) u1),
          total-voters: (+ (get total-voters proposal) u1)
        }))
        (map-set proposals proposal-id (merge proposal {
          no-votes: (+ (get no-votes proposal) u1),
          total-voters: (+ (get total-voters proposal) u1)
        }))
      )
      (ok true)
    )
  )
)

(define-public (close-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found)))
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get creator proposal))) err-owner-only)
    (asserts! (get active proposal) err-voting-closed)
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-active)
    
    (map-set proposals proposal-id (merge proposal {active: false}))
    (ok true)
  )
)

(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

(define-public (emergency-close-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active proposal) err-voting-closed)
    
    (map-set proposals proposal-id (merge proposal {active: false}))
    (ok true)
  )
)

(define-public (withdraw-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (stx-transfer? amount (as-contract tx-sender) contract-owner)
  )
)



(define-map delegations principal principal)

(define-read-only (get-delegate (delegator principal))
  (map-get? delegations delegator)
)

(define-read-only (has-delegate (delegator principal))
  (is-some (map-get? delegations delegator))
)

(define-read-only (get-effective-voter (original-voter principal))
  (default-to original-voter (map-get? delegations original-voter))
)

(define-public (set-delegate (delegate principal))
  (let ((resident (unwrap! (map-get? residents tx-sender) err-not-registered)))
    (asserts! (get registered resident) err-not-registered)
    (asserts! (not (is-eq tx-sender delegate)) err-self-delegation)
    (asserts! (is-some (map-get? residents delegate)) err-invalid-delegate)
    (asserts! (get registered (unwrap-panic (map-get? residents delegate))) err-invalid-delegate)
    
    (map-set delegations tx-sender delegate)
    (ok true)
  )
)

(define-public (remove-delegate)
  (let ((resident (unwrap! (map-get? residents tx-sender) err-not-registered)))
    (asserts! (get registered resident) err-not-registered)
    (asserts! (has-delegate tx-sender) err-not-delegate)
    
    (map-delete delegations tx-sender)
    (ok true)
  )
)

(define-public (vote-as-delegate (proposal-id uint) (vote-yes bool) (delegator principal))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    (delegator-resident (unwrap! (map-get? residents delegator) err-not-registered))
    (delegate-resident (unwrap! (map-get? residents tx-sender) err-not-registered))
    (current-delegate (unwrap! (map-get? delegations delegator) err-not-delegate))
    (existing-vote (map-get? votes {proposal-id: proposal-id, voter: delegator}))
  )
    (asserts! (get registered delegator-resident) err-not-registered)
    (asserts! (get registered delegate-resident) err-not-registered)
    (asserts! (is-eq tx-sender current-delegate) err-not-delegate)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-voting-active proposal-id) err-voting-closed)
    
    (map-set votes {proposal-id: proposal-id, voter: delegator} {
      vote: vote-yes,
      block-height: stacks-block-height
    })
    
    (let (
      (current-voters (default-to (list) (map-get? proposal-voters proposal-id)))
      (new-voters (unwrap! (as-max-len? (append current-voters delegator) u200) err-invalid-vote))
    )
      (map-set proposal-voters proposal-id new-voters)
      
      (if vote-yes
        (map-set proposals proposal-id (merge proposal {
          yes-votes: (+ (get yes-votes proposal) u1),
          total-voters: (+ (get total-voters proposal) u1)
        }))
        (map-set proposals proposal-id (merge proposal {
          no-votes: (+ (get no-votes proposal) u1),
          total-voters: (+ (get total-voters proposal) u1)
        }))
      )
      (ok true)
    )
  )
)



(define-map resident-reputation principal
  {
    current-score: uint,
    proposals-created: uint,
    votes-cast: uint,
    streak-days: uint,
    last-activity-block: uint
  }
)

(define-read-only (get-reputation (resident principal))
  (default-to {
    current-score: base-reputation,
    proposals-created: u0,
    votes-cast: u0,
    streak-days: u0,
    last-activity-block: u0
  } (map-get? resident-reputation resident))
)

(define-read-only (calculate-voting-weight (voter principal))
  (let ((reputation (get-reputation voter)))
    (/ (get current-score reputation) u100)
  )
)

(define-read-only (get-reputation-tier (resident principal))
  (let ((score (get current-score (get-reputation resident))))
    (if (<= score u200) "Bronze"
      (if (<= score u500) "Silver" 
        (if (<= score u800) "Gold" "Platinum")
      )
    )
  )
)

(define-private (update-reputation (resident principal) (activity-type (string-ascii 20)))
  (let (
    (current-rep (get-reputation resident))
    (bonus (if (is-eq activity-type "vote") participation-bonus proposal-creation-bonus))
    (new-score (if (<= (+ (get current-score current-rep) bonus) max-reputation)
                   (+ (get current-score current-rep) bonus)
                   max-reputation))
  )
    (map-set resident-reputation resident (merge current-rep {
      current-score: new-score,
      votes-cast: (if (is-eq activity-type "vote") 
                    (+ (get votes-cast current-rep) u1) 
                    (get votes-cast current-rep)),
      proposals-created: (if (is-eq activity-type "proposal") 
                           (+ (get proposals-created current-rep) u1) 
                           (get proposals-created current-rep)),
      last-activity-block: stacks-block-height
    }))
  )
)



(define-map proposal-categories uint (string-ascii 20))
(define-map category-stats (string-ascii 20) 
  {
    total-proposals: uint,
    total-votes: uint,
    avg-participation: uint
  }
)

(define-read-only (is-valid-category (category (string-ascii 20)))
  (or 
    (is-eq category category-infrastructure)
    (or 
      (is-eq category category-safety)
      (or 
        (is-eq category category-events)
        (or 
          (is-eq category category-budget)
          (is-eq category category-environmental)
        )
      )
    )
  )
)

(define-read-only (get-proposal-category (proposal-id uint))
  (map-get? proposal-categories proposal-id)
)

(define-read-only (get-category-stats (category (string-ascii 20)))
  (default-to {total-proposals: u0, total-votes: u0, avg-participation: u0}
    (map-get? category-stats category))
)

(define-read-only (get-proposals-by-category (category (string-ascii 20)))
  (filter is-category-match 
    (map get-proposal-with-category (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10))
  )
)

(define-read-only (get-proposal-with-category (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (some {
      id: proposal-id,
      title: (get title proposal),
      category: (default-to "uncategorized" (map-get? proposal-categories proposal-id)),
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      active: (get active proposal)
    })
    none
  )
)

(define-read-only (is-category-match (proposal-opt (optional {id: uint, title: (string-ascii 200), category: (string-ascii 20), yes-votes: uint, no-votes: uint, active: bool})))
  (match proposal-opt
    proposal true
    false
  )
)

(define-public (set-proposal-category (proposal-id uint) (category (string-ascii 20)))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found)))
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get creator proposal))) err-owner-only)
    (asserts! (is-valid-category category) err-invalid-vote)
    
    (map-set proposal-categories proposal-id category)
    (update-category-stats category)
    (ok true)
  )
)

(define-private (update-category-stats (category (string-ascii 20)))
  (let ((current-stats (get-category-stats category)))
    (map-set category-stats category {
      total-proposals: (+ (get total-proposals current-stats) u1),
      total-votes: (get total-votes current-stats),
      avg-participation: (get avg-participation current-stats)
    })
  )
)

(define-map proposal-milestones uint (list 10 {description: (string-ascii 100), completed: bool, completion-block: uint}))
(define-map milestone-count uint uint)

(define-read-only (get-proposal-milestones (proposal-id uint))
  (default-to (list) (map-get? proposal-milestones proposal-id))
)

(define-read-only (get-milestone-progress (proposal-id uint))
  (let ((milestones (get-proposal-milestones proposal-id)))
    (ok {
      total: (len milestones),
      completed: (len (filter is-milestone-complete milestones)),
      progress-percentage: (if (> (len milestones) u0)
        (/ (* (len (filter is-milestone-complete milestones)) u100) (len milestones))
        u0)
    })
  )
)

(define-read-only (is-milestone-complete (milestone {description: (string-ascii 100), completed: bool, completion-block: uint}))
  (get completed milestone)
)

(define-public (add-milestone (proposal-id uint) (description (string-ascii 100)))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    (current-milestones (default-to (list) (map-get? proposal-milestones proposal-id)))
  )
    (asserts! (or (is-eq tx-sender (get creator proposal)) (is-eq tx-sender contract-owner)) err-owner-only)
    (asserts! (not (get active proposal)) err-proposal-active)
    (asserts! (> (get yes-votes proposal) (get no-votes proposal)) err-proposal-not-approved)
    
    (let ((new-milestone {description: description, completed: false, completion-block: u0}))
      (match (as-max-len? (append current-milestones new-milestone) u10)
        updated-list (begin
          (map-set proposal-milestones proposal-id updated-list)
          (ok true)
        )
        err-max-milestones-reached
      )
    )
  )
)

(define-public (complete-milestone (proposal-id uint) (milestone-index uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    (milestones (unwrap! (some (get-proposal-milestones proposal-id)) err-milestone-not-found))
    (target-milestone (unwrap! (element-at? milestones milestone-index) err-milestone-not-found))
  )
    (asserts! (or (is-eq tx-sender (get creator proposal)) (is-eq tx-sender contract-owner)) err-owner-only)
    (asserts! (not (get completed target-milestone)) err-milestone-already-complete)
    
    (let ((updated-milestone (merge target-milestone {completed: true, completion-block: stacks-block-height})))
      (map-set proposal-milestones proposal-id 
        (unwrap! (replace-at? milestones milestone-index updated-milestone) err-milestone-not-found))
      (ok true)
    )
  )
)

(define-map proposal-funding uint
  {
    goal: uint,
    collected: uint,
    released: uint,
    active: bool
  }
)

(define-map pledges {proposal-id: uint, pledger: principal} uint)
(define-map total-pledgers uint uint)

(define-read-only (get-funding-status (proposal-id uint))
  (default-to {goal: u0, collected: u0, released: u0, active: false}
    (map-get? proposal-funding proposal-id))
)

(define-read-only (get-pledge (proposal-id uint) (pledger principal))
  (default-to u0 (map-get? pledges {proposal-id: proposal-id, pledger: pledger}))
)

(define-read-only (get-funding-progress (proposal-id uint))
  (let ((funding (get-funding-status proposal-id)))
    (if (> (get goal funding) u0)
      (/ (* (get collected funding) u100) (get goal funding))
      u0)
  )
)

(define-public (set-funding-goal (proposal-id uint) (goal uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found)))
    (asserts! (is-eq tx-sender (get creator proposal)) err-owner-only)
    (asserts! (>= goal min-pledge) err-invalid-pledge)
    (map-set proposal-funding proposal-id {goal: goal, collected: u0, released: u0, active: true})
    (ok true)
  )
)

(define-public (pledge-to-proposal (proposal-id uint) (amount uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    (funding (get-funding-status proposal-id))
    (current-pledge (get-pledge proposal-id tx-sender))
  )
    (asserts! (>= amount min-pledge) err-invalid-pledge)
    (asserts! (get active funding) err-voting-closed)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set pledges {proposal-id: proposal-id, pledger: tx-sender} (+ current-pledge amount))
    (map-set proposal-funding proposal-id (merge funding {collected: (+ (get collected funding) amount)}))
    (ok true)
  )
)

(define-public (release-milestone-funds (proposal-id uint) (milestone-index uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    (funding (get-funding-status proposal-id))
    (milestones (get-proposal-milestones proposal-id))
    (milestone (unwrap! (element-at? milestones milestone-index) err-milestone-not-found))
    (release-amount (/ (get collected funding) (len milestones)))
  )
    (asserts! (get completed milestone) err-milestone-already-complete)
    (asserts! (<= (+ (get released funding) release-amount) (get collected funding)) err-invalid-vote)
    (try! (as-contract (stx-transfer? release-amount tx-sender (get creator proposal))))
    (map-set proposal-funding proposal-id (merge funding {released: (+ (get released funding) release-amount)}))
    (ok release-amount)
  )
)