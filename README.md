# 🏘️ Neighborhood Voting App

A decentralized voting platform built on Stacks blockchain for homeowner associations and local cooperatives. Enable transparent, secure, and tamper-proof community decision-making! 🗳️

## ✨ Features

- 🏠 **Resident Registration**: Secure registration system with fee-based verification
- 📝 **Proposal Creation**: Community members can create voting proposals
- 🗳️ **Transparent Voting**: Yes/No voting with real-time results
- ⏰ **Time-bound Voting**: Proposals have configurable duration limits  
- 🔒 **Anti-fraud Protection**: One vote per registered resident
- 📊 **Results Tracking**: View voting outcomes and participation stats
- 👑 **Admin Controls**: Owner can manage fees and emergency close proposals

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new neighborhood-voting
cd neighborhood-voting
```

Replace the contract file with the provided code and deploy:

```bash
clarinet check
clarinet test
clarinet deploy
```

## 📖 Usage Guide

### 1. Register as Resident 🏡
```clarity
(contract-call? .neighborhood-voting-app register-resident "123 Main Street")
```

### 2. Create a Proposal 📋
```clarity
(contract-call? .neighborhood-voting-app create-proposal 
  "Install New Playground Equipment" 
  "Proposal to install new playground equipment in the community park"
  u1440) ;; 1440 blocks ≈ 10 days
```

### 3. Vote on Proposals ✅
```clarity
;; Vote YES
(contract-call? .neighborhood-voting-app vote u1 true)

;; Vote NO  
(contract-call? .neighborhood-voting-app vote u1 false)
```

### 4. Check Results 📈
```clarity
(contract-call? .neighborhood-voting-app get-proposal-results u1)
```

## 🔧 Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-resident` | Get resident registration info |
| `get-proposal` | Get proposal details |
| `get-vote` | Check specific vote |
| `is-voting-active` | Check if proposal is accepting votes |
| `get-proposal-results` | Get voting results |
| `get-all-proposals` | List all proposals |

## 🛠️ Admin Functions

- `set-registration-fee`: Update registration cost
- `emergency-close-proposal`: Force close active proposal
- `withdraw-fees`: Withdraw collected registration fees

## 💰 Economics

- **Registration Fee**: 1 STX (configurable)
- **Voting**: Free for registered residents
- **Proposal Creation**: Free for registered residents

## 🔐 Security Features

- ✅ Prevents double voting
- ✅ Time-bound proposal voting
- ✅ Registration verification required
- ✅ Owner-only admin functions
- ✅ Emergency controls available

## 🏗️ Contract Architecture

The contract uses three main data structures:
- **Residents Map**: Stores registration and address info
- **Proposals Map**: Contains proposal details and vote counts  
- **Votes Map**: Records individual voting choices

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Test thoroughly with Clarinet
4. Submit pull request

## 📄 License

MIT License - Build amazing community tools! 🚀

---

*Made with ❤️ for stronger communities*
```

## Git Commit Message
```
feat: implement neighborhood voting smart contract with resident registration and proposal system
```

## GitHub Pull Request Title
```
🏘️ Add Neighborhood Voting Smart Contract for Community Decision Making
```

## GitHub Pull Request Description
```markdown
## Summary
Added a comprehensive neighborhood voting smart contract that enables homeowner associations and local cooperatives to conduct transparent, blockchain-based voting.

## What's Added
- **Resident Registration System**: Fee-based registration with address verification
- **Proposal Management**: Create, vote on, and close community proposals  
- **Voting Mechanism**: Secure yes/no voting with anti-fraud protection
- **Results Tracking**: Real-time vote counting and outcome determination
- **Admin Controls**: Owner functions for fee management and emergency controls
- **Mobile-Friendly Design**: Clean contract interface suitable for mobile dApps

## Key Features
✅ One vote per registered resident  
✅ Time-bound voting periods  
✅ Transparent results  
✅ Emergency admin controls  
✅ Fee-based registration system  
✅ Complete audit trail  

## Testing
- All functions tested with Clarinet
- Error handling for edge cases
- Gas optimization implemented

Ready for community deployment! 🚀
