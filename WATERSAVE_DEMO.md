# WaterSave Demo Guide 🌊

This guide demonstrates how to use the WaterSave water conservation token system to incentivize water conservation in your community.

## Overview

WaterSave rewards citizens with WSAVE tokens for conserving water. The lower your water usage, the more tokens you earn!

### Conservation Tiers & Rewards

| Tier | Usage (gallons/month) | Reward Multiplier | Example Reward |
|------|----------------------|------------------|----------------|
| 🏆 Platinum | 0 - 3,000 | 3x | 3 WSAVE tokens |
| 🥇 Gold | 3,001 - 5,000 | 2x | 2 WSAVE tokens |
| 🥈 Silver | 5,001 - 7,000 | 1.5x | 1.5 WSAVE tokens |
| 🥉 Bronze | 7,001 - 10,000 | 1x | 1 WSAVE token |
| 📊 Standard | 10,000+ | 0x | No rewards |

## Getting Started

### 1. Register as a User

First, citizens need to register for the conservation program:

```clarinet
(contract-call? .water-save register-user)
```

**Expected Result:** `(ok "User registered successfully")`

### 2. Check Conservation Tiers

View available conservation tiers and their rewards:

```clarinet
(contract-call? .water-save get-conservation-tier "PLATINUM")
(contract-call? .water-save get-conservation-tier "GOLD")
(contract-call? .water-save get-conservation-tier "SILVER")
(contract-call? .water-save get-conservation-tier "BRONZE")
```

### 3. Report Water Usage

Citizens report their monthly water consumption (in gallons):

```clarinet
;; Report 2,500 gallons for period 1 (Platinum tier!)
(contract-call? .water-save report-water-usage u2500 u1)
```

**Expected Result:** 
```
(ok {
  period: u1, 
  usage: u2500, 
  tier: "PLATINUM", 
  reward: u3000000
})
```

### 4. Utility Verification

Water utilities verify usage reports and distribute rewards:

```clarinet
;; Admin registers a utility partner
(contract-call? .water-save register-utility 
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG 
  "Metro City Water Department" 
  "Metro City")

;; Utility verifies usage and distributes rewards
(contract-call? .water-save verify-and-reward 
  'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5 
  u1)
```

### 5. Check Balance

Users can check their WSAVE token balance:

```clarinet
(contract-call? .water-save get-balance 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)
```

**Expected Result:** `(ok u3000000)` (3 WSAVE tokens)

### 6. Transfer Tokens

Users can transfer tokens to other participants:

```clarinet
(contract-call? .water-save transfer 
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG 
  u1500000)  ;; Transfer 1.5 WSAVE tokens
```

## Real-World Usage Scenarios

### Scenario 1: Platinum Conservationist Family 🏆

The Johnson family consistently uses only 2,800 gallons per month:

1. **Registration:** Join WaterSave program
2. **Monthly Reporting:** Report 2,800 gallons → Platinum tier
3. **Verification:** City Water Department verifies usage
4. **Rewards:** Receive 3 WSAVE tokens
5. **Community Impact:** Use tokens for municipal services or transfer to neighbors in need

### Scenario 2: Gold Standard Apartment 🥇

Urban apartment dweller uses 4,200 gallons:

1. **Registration & Reporting:** 4,200 gallons → Gold tier
2. **Rewards:** Earn 2 WSAVE tokens monthly
3. **Trading:** Exchange tokens with Platinum users for water conservation tips

### Scenario 3: Community Water Bank 💧

Neighborhood creates a community conservation pool:

1. **Collection:** Residents contribute excess WSAVE tokens
2. **Distribution:** Help families during high-usage months (summer, emergencies)
3. **Incentives:** Fund conservation equipment purchases

## Administrative Functions

### For Water Utilities

```clarinet
;; Register as utility partner (admin only)
(contract-call? .water-save register-utility 
  principal-address 
  "Utility Name" 
  "Service Area")

;; Verify user reports and distribute rewards
(contract-call? .water-save verify-and-reward user-principal period)
```

### For System Administrators

```clarinet
;; Advance to next reporting period
(contract-call? .water-save advance-period)

;; Check program statistics
(contract-call? .water-save get-program-stats)
```

## Program Statistics & Transparency

Monitor program effectiveness:

```clarinet
(contract-call? .water-save get-program-stats)
```

**Returns:**
- Current reporting period
- Total registered users
- Total rewards distributed
- Token supply

## Integration with CivicX

WaterSave integrates with the broader CivicX governance platform:

### Entity Types
- **Water Utilities** (`ENTITY-WATER-UTILITY`): Municipal water departments
- **Conservation Programs** (`ENTITY-CONSERVATION-PROGRAM`): Environmental initiatives
- **Environmental Agencies** (`ENTITY-ENVIRONMENTAL-AGENCY`): Regulatory bodies

### Governance Records
All conservation activities are recorded as governance records:
- Water usage reports
- Token distributions
- Program policy changes
- Community conservation initiatives

## Environmental Impact

### Expected Outcomes
- **Water Savings:** 15-30% reduction in residential usage
- **Community Engagement:** Increased awareness of water conservation
- **Behavioral Change:** Long-term sustainable practices
- **Economic Benefits:** Lower utility costs for participants

### Measurement & Reporting
The system provides transparent metrics for:
- Total water saved across all participants
- Conservation tier distribution
- Token circulation and utility
- Program participation rates

## Technical Implementation

### Smart Contract Architecture
- **Tokenomics:** Fixed base reward with tier-based multipliers
- **Verification:** Utility partner validation system
- **Transparency:** All transactions recorded on blockchain
- **Governance:** Integrated with CivicX entity management

### Security Features
- **Authorization:** Only registered utilities can verify usage
- **Audit Trail:** Complete history of all conservation activities
- **Data Integrity:** Cryptographic verification of usage reports
- **Access Control:** Role-based permissions for different entities

## Getting Help

### For Citizens
- Contact your local water utility for registration assistance
- Check with city hall for participating utilities
- Join community conservation groups

### For Utilities
- Register through your municipal CivicX administrator
- Request training on verification procedures
- Access utility partner dashboard for bulk operations

### For Administrators
- Review CivicX documentation for entity management
- Set up conservation program policies
- Monitor system health and performance metrics

---

**Start conserving water and earning WSAVE tokens today!** 🌊💚

*Building sustainable communities through transparent incentives and blockchain governance.*