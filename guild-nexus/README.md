# GuildNexus

A decentralized membership management smart contract built on Stacks blockchain using Clarity language. GuildNexus enables organizations to manage tiered memberships, collect fees automatically, and facilitate governance through weighted voting systems.

## 🏛️ Overview

GuildNexus provides a comprehensive solution for decentralized organizations, professional guilds, and communities to manage memberships with automated fee collection, tier-based access controls, and democratic governance. The protocol supports three membership tiers with different benefits and voting powers.

## ✨ Features

- **Tiered Membership System**: Basic, Premium, and VIP tiers with different pricing and benefits
- **Automated Fee Collection**: Smart contract handles membership payments and renewals
- **Weighted Governance**: Voting power based on membership tier
- **Treasury Management**: Automated fund collection and balance tracking
- **Membership Lifecycle**: Join, renew, upgrade, and manage member status
- **Proposal System**: Create and vote on governance proposals with time limits
- **Access Control**: Tier-based permissions for proposals and voting
- **Emergency Controls**: Admin functions for member management

## 📁 Project Structure

```
guild-nexus/
├── contracts/
│   └── member-registry.clar           # Main membership management contract
├── tests/
│   └── member-registry_test.ts        # Contract test suite
├── settings/
│   ├── Devnet.toml                    # Development network configuration
│   ├── Testnet.toml                   # Testnet configuration
│   └── Mainnet.toml                   # Mainnet configuration
├── Clarinet.toml                      # Project configuration
├── README.md                          # This file
└── .gitignore                         # Git ignore rules
```

## 🔧 Smart Contract Details

### Contract Name: `member-registry`

### Membership Tiers

| Tier | Price | Voting Power | Duration |
|------|-------|--------------|----------|
| Basic | 5 STX | 1 vote | 1 year |
| Premium | 15 STX | 3 votes | 1 year |
| VIP | 30 STX | 5 votes | 1 year |

### Core Functions

#### Public Functions

**`join-membership`**
- Join the organization with specified membership tier
- Requires payment of tier-specific fee
- Parameters: `tier` (uint: 1=Basic, 2=Premium, 3=VIP)

**`renew-membership`**
- Renew existing membership for another year
- Uses same tier and pricing as current membership
- No parameters required

**`upgrade-tier`**
- Upgrade to higher membership tier
- Pays differential cost between tiers
- Parameters: `new-tier` (uint)

**`create-proposal`**
- Create governance proposal for member voting
- Requires active membership
- Parameters: `title` (string-ascii 100), `description` (string-ascii 500), `min-tier` (uint)

**`vote-on-proposal`**
- Vote on existing governance proposals
- Voting power based on membership tier
- Parameters: `proposal-id` (uint), `vote-for` (bool)

**`deactivate-member`** (Admin Only)
- Emergency function to deactivate problematic members
- Parameters: `member` (principal)

#### Read-Only Functions

**`get-member-info`**
- Retrieve complete member information
- Parameters: `member` (principal)
- Returns: Tier, join date, expiry, voting power, total paid, active status

**`get-proposal`**
- Get proposal details and voting results
- Parameters: `proposal-id` (uint)
- Returns: Creator, title, description, votes, end block, execution status

**`is-active-member`**
- Check if member has active, non-expired membership
- Parameters: `member` (principal)
- Returns: Boolean active status

**`get-contract-stats`**
- Get organization statistics
- Returns: Total members, treasury balance, next proposal ID

### Data Maps

**`members`**
- Stores comprehensive member information
- Key: `{ member: principal }`
- Value: Tier, dates, voting power, payment history, status

**`proposals`**
- Tracks all governance proposals
- Key: `{ proposal-id: uint }`
- Value: Creator, content, vote counts, timing, requirements

**`votes`**
- Records individual votes on proposals
- Key: `{ voter: principal, proposal-id: uint }`
- Value: Vote choice and voting power used

## 🔒 Security Features

- **Payment Validation**: Ensures sufficient balance before processing
- **Membership Verification**: Active membership required for governance
- **Duplicate Prevention**: Prevents multiple memberships or votes
- **Tier Validation**: Validates tier requirements and upgrades
- **Time Controls**: Proposal voting windows and membership expiry
- **Admin Controls**: Emergency member deactivation capabilities

## 💰 Economic Model

### Fee Structure
- **Join Fees**: One-time payment for membership tier
- **Renewal Fees**: Annual renewal at same tier price
- **Upgrade Fees**: Differential cost between tiers
- **Treasury Growth**: All fees contribute to organization treasury

### Governance Incentives
- **Weighted Voting**: Higher tiers have more influence
- **Tier Requirements**: Some proposals may require minimum tier
- **Participation**: Active membership required for all governance

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm/yarn
- Stacks wallet with STX tokens

### Installation

1. Clone the repository:
```bash
git clone https://github.com/your-org/guild-nexus
cd guild-nexus
```

2. Install dependencies:
```bash
clarinet install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

### Deployment

#### Devnet
```bash
clarinet integrate
```

#### Testnet
```bash
clarinet deploy --testnet
```

#### Mainnet
```bash
clarinet deploy --mainnet
```

## 🧪 Testing

Run comprehensive tests to verify contract functionality:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/member-registry_test.ts

# Run with coverage report
clarinet test --coverage
```

## 📝 Usage Examples

### Join as Premium Member
```clarity
(contract-call? .member-registry join-membership u2)
```

### Create Governance Proposal
```clarity
(contract-call? .member-registry create-proposal 
  "Increase Treasury Allocation" 
  "Proposal to allocate 50% of treasury for development" 
  u2)
```

### Vote on Proposal
```clarity
(contract-call? .member-registry vote-on-proposal u1 true)
```

### Check Member Status
```clarity
(contract-call? .member-registry is-active-member 'SP1ABC...)
```

### Upgrade Membership Tier
```clarity
(contract-call? .member-registry upgrade-tier u3)
```

## 🎯 Use Cases

### Professional Organizations
- **Tech Guilds**: Software developer organizations
- **Trade Associations**: Industry-specific membership groups
- **Professional Networks**: Career-focused communities

### Community Management
- **DAOs**: Decentralized autonomous organizations
- **Gaming Guilds**: Online gaming communities
- **Content Creator Collectives**: Creator economy groups

### Business Applications
- **Subscription Services**: Tiered access platforms
- **Membership Clubs**: Exclusive access organizations
- **Coworking Spaces**: Shared workspace management

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines
- Follow Clarity coding standards
- Add comprehensive tests for new features
- Update documentation for API changes
- Ensure gas optimization for cost efficiency

## 📊 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Unauthorized access attempt |
| 101 | ERR-ALREADY-MEMBER | User already has membership |
| 102 | ERR-NOT-MEMBER | User is not a member |
| 103 | ERR-INSUFFICIENT-PAYMENT | Insufficient STX for payment |
| 104 | ERR-INVALID-TIER | Invalid membership tier |
| 105 | ERR-MEMBERSHIP-EXPIRED | Membership has expired |
| 106 | ERR-INVALID-PROPOSAL | Invalid proposal or voting period ended |

## 🛣️ Roadmap

### Phase 1: Core Features ✅
- Basic membership management
- Tiered pricing system
- Governance voting
- Treasury management

### Phase 2: Enhanced Features 🚧
- Member referral system
- Skill verification badges
- Event management and RSVP
- Member directory and networking

### Phase 3: Advanced Features 📋
- Cross-organization partnerships
- Revenue sharing mechanisms
- Integration with external services
- Mobile app compatibility

### Phase 4: Ecosystem 🌟
- Multi-chain deployment
- API gateway for external apps
- Analytics and reporting dashboard
- Machine learning member insights

## 🔮 Future Enhancements

- **NFT Membership Cards**: Visual membership representation
- **Reputation System**: Track member contributions and activities
- **Delegation**: Allow members to delegate voting power
- **Subscription Management**: Automated recurring payments
- **Integration Hub**: Connect with external tools and services

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language documentation and community
- Open-source governance and DAO research
- Membership management best practices

## 📞 Support

- **Documentation**: [Stacks Documentation](https://docs.stacks.co/)
- **Community**: [Stacks Discord](https://discord.gg/stacks)
- **Issues**: Create an issue on GitHub
- **Contact**: Reach out to the development team