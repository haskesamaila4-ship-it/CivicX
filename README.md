# CivicX - Open Civic Records System 🗂️

## Overview

CivicX is a decentralized platform for creating immutable governance data and civic records on the Stacks blockchain. It provides transparent, tamper-proof storage for government proceedings, civic decisions, public records, and governance activities, ensuring accountability and public access to critical civic information.

## Features

### Core Functionality
- **Immutable Record Storage**: Store governance documents, meeting minutes, and civic decisions permanently
- **Public Transparency**: All records are publicly accessible and verifiable on the blockchain
- **Civic Entity Management**: Register and manage government bodies, departments, and officials
- **Document Verification**: Cryptographic hashing ensures document integrity
- **Access Controls**: Role-based permissions for different types of civic entities
- **Audit Trail**: Complete history of all governance actions and decisions

### Smart Contracts

#### 1. Governance Records (`governance-records.clar`)
The main contract that handles:
- Document storage and retrieval
- Record categorization and indexing
- Public access to governance data
- Document verification and integrity checks
- Meeting minutes and proceedings storage
- Voting records and outcomes

#### 2. Civic Registry (`civic-registry.clar`)
Manages the civic ecosystem:
- Government entity registration
- Official role assignments
- Permission management
- Entity verification and authentication
- Department and agency tracking
- Water utility and conservation program registration

#### 3. WaterSave (`water-save.clar`) 🌊
A water conservation token system that rewards citizens for low usage:
- **Token Rewards**: Citizens earn WSAVE tokens for conservation
- **Usage Tracking**: Monthly water usage reporting and verification
- **Conservation Tiers**: Platinum, Gold, Silver, Bronze reward levels
- **Utility Integration**: Water departments can verify usage reports
- **Peer Transfers**: Citizens can transfer conservation tokens
- **Transparent Metrics**: Public program statistics and user progress

## Contract Architecture

### Data Structures

**Governance Record**:
- `id`: Unique record identifier
- `entity-id`: ID of the civic entity creating the record
- `category`: Type of governance record (meeting, vote, policy, etc.)
- `title`: Record title or subject
- `content-hash`: Hash of the actual document content
- `timestamp`: Block height when recorded
- `public-access`: Whether the record is publicly accessible
- `classification`: Security/privacy classification level
- `related-records`: List of related record IDs

**Civic Entity**:
- `entity-id`: Unique identifier for the civic entity
- `name`: Official name of the entity
- `entity-type`: Type (department, agency, office, water utility, etc.)
- `jurisdiction`: Geographic or functional jurisdiction
- `contact-info`: Public contact information
- `is-verified`: Verification status
- `permissions`: What actions the entity can perform
- `registration-height`: Block when registered

**WaterSave User**:
- `user`: Principal address of the conservation participant
- `total-balance`: Current WSAVE token balance
- `current-period-usage`: Water usage in gallons for current period
- `conservation-level`: Current tier (Platinum, Gold, Silver, Bronze)
- `total-rewards-earned`: Lifetime conservation token rewards
- `is-active`: Whether user is actively participating

**Water Usage Report**:
- `user`: Principal of the reporting user
- `period`: Reporting period identifier
- `gallons-used`: Water consumption in gallons
- `verified`: Whether utility has verified the report
- `reward-amount`: WSAVE tokens earned for this period
- `conservation-tier`: Achieved conservation level

## Usage

### For Government Entities
1. Register as a verified civic entity
2. Submit governance records and documents
3. Maintain transparent records of proceedings
4. Provide public access to non-sensitive information

### For Citizens
1. Access public governance records
2. Verify document authenticity through hashes
3. Track government decision-making processes
4. Participate in transparent governance
5. **Join Water Conservation**: Register for WaterSave program
6. **Report Usage**: Submit monthly water consumption
7. **Earn Rewards**: Receive WSAVE tokens for conservation
8. **Track Progress**: Monitor conservation tier and achievements

### For Oversight Bodies
1. Monitor government activities and decisions
2. Audit record-keeping practices
3. Ensure compliance with transparency requirements
4. Track policy implementation and outcomes

## Security Features

- **Immutable Storage**: Records cannot be altered once stored
- **Cryptographic Integrity**: Document hashes prevent tampering
- **Role-Based Access**: Only authorized entities can create records
- **Public Verification**: Citizens can verify document authenticity
- **Audit Logging**: Complete history of all system interactions
- **Privacy Controls**: Sensitive information can be properly classified

## WaterSave Conservation Tiers 💧

### Reward Structure
Users earn WSAVE tokens based on their monthly water consumption:

- **🏆 Platinum (0-3,000 gallons)**: 3x rewards - Ultra-efficient conservation
- **🥇 Gold (3,001-5,000 gallons)**: 2x rewards - Excellent conservation
- **🥈 Silver (5,001-7,000 gallons)**: 1.5x rewards - Good conservation
- **🥉 Bronze (7,001-10,000 gallons)**: 1x rewards - Basic conservation
- **📊 Standard (10,000+ gallons)**: No rewards - Encouragement to conserve

### Token Economics
- Base reward: 1 WSAVE token per period
- Multipliers applied based on conservation tier
- Tokens are transferable between users
- Verified by authorized water utility partners

## Record Categories

### Public Records
- Meeting minutes and agendas
- Policy announcements
- Budget documents
- Election results
- Public hearing transcripts

### Administrative Records
- Internal procedures
- Department communications
- Staff assignments
- Resource allocations

### Legislative Records
- Bill texts and amendments
- Voting records
- Committee reports
- Public testimony

### Regulatory Records
- Rule changes
- Compliance reports
- Enforcement actions
- Permit approvals

## Development

### Prerequisites
- Clarinet CLI tool
- Node.js and npm
- Stacks wallet for testing

### Installation
```bash
git clone <repository-url>
cd CivicX
npm install
```

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## Contract Functions

### Public Functions

#### Governance & Registry
- `create-record`: Submit a new governance record
- `register-entity`: Register a new civic entity
- `verify-entity`: Verify a civic entity's authenticity
- `update-permissions`: Modify entity permissions
- `classify-record`: Set record classification level

#### WaterSave Conservation
- `register-user`: Join the water conservation program
- `report-water-usage`: Submit monthly water consumption data
- `verify-and-reward`: Utility verifies usage and distributes tokens
- `transfer`: Send WSAVE tokens to another user
- `register-utility`: Register water utility partner (admin only)
- `advance-period`: Move to next reporting period (admin only)

### Read-Only Functions

#### Governance & Registry
- `get-record`: Retrieve a governance record by ID
- `get-entity-info`: Get civic entity information
- `get-records-by-category`: Filter records by category
- `get-records-by-entity`: Get all records from an entity
- `verify-document-hash`: Verify document integrity
- `count-total-records`: Get total number of records

#### WaterSave Conservation
- `get-user-info`: Get user's conservation profile and balance
- `get-usage-report`: Retrieve water usage report for a period
- `get-conservation-tier`: Get tier information and reward multipliers
- `get-utility-info`: Get water utility partner information
- `get-token-info`: Get WSAVE token details (name, symbol, supply)
- `get-program-stats`: Get overall program statistics
- `get-balance`: Get user's current WSAVE token balance

## Privacy and Classification

### Classification Levels
1. **PUBLIC**: Freely accessible to all citizens
2. **RESTRICTED**: Limited access for specific purposes
3. **CONFIDENTIAL**: Protected sensitive information
4. **INTERNAL**: Administrative use only

### Privacy Protection
- Personal information is properly redacted
- Sensitive data uses content hashing only
- Classification prevents unauthorized access
- Compliance with government privacy laws

## Compliance Features

- **FOIA Compliance**: Supports Freedom of Information Act requests
- **Retention Policies**: Implements proper record retention
- **Audit Standards**: Meets government auditing requirements
- **Accessibility**: Ensures public access to required information

## Benefits

### For Government
- Increased transparency and accountability
- Reduced administrative overhead
- Improved record keeping and organization
- Enhanced public trust through openness

### For Citizens
- Direct access to government information
- Ability to verify official documents
- Transparent view of decision-making processes
- Reduced barriers to civic engagement

### For Democracy
- Strengthened democratic institutions
- Reduced corruption through transparency
- Improved government accountability
- Enhanced civic participation

## Contributing

We welcome contributions to improve civic transparency! Please:

1. Fork the repository
2. Create a feature branch
3. Write tests for your changes
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

CivicX is designed to enhance government transparency and public access to information. Users should verify critical information through official channels. The system is designed to complement, not replace, existing government record-keeping systems.

## Support

For questions, issues, or contributions, please open an issue on our GitHub repository or contact our development team.

---

*Building transparent, accountable governance through blockchain technology.*