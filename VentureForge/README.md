# VentureForge 🚀

A decentralized startup incubation platform built on the Stacks blockchain that enables milestone-based investment and investor consensus for early-stage ventures.

## Overview

VentureForge revolutionizes startup funding by creating a transparent, decentralized platform where founders can pitch their ventures, investors can make informed decisions through due diligence periods, and capital is released based on milestone completion. The platform uses a consensus-based approach where investor confidence determines funding outcomes.

## Key Features

### 🎯 **Milestone-Based Funding**
- Capital is released in development sprints rather than lump sums
- Each sprint requires deliverable demonstrations
- Reduces risk for investors and ensures accountability

### 🤝 **Investor Consensus**
- 68% investor confidence threshold required for venture backing
- Weighted voting based on stake amounts
- Transparent decision-making process

### ⏰ **Due Diligence Period**
- 7.5-day evaluation window for each venture
- Investors can review pitch decks and business strategies
- Time-limited decision making prevents indefinite delays

### 💰 **Risk Management**
- Minimum investment threshold (0.05 STX)
- Maximum venture capital limit (20,000 STX)
- Stake-based investor weighting system

## Contract Architecture

### Core Data Structures

#### StartupVentures Map
Stores comprehensive venture information including:
- Founder details and pitch materials
- Capital requirements and sprint structure
- Current status and investor sentiment tracking
- Due diligence timeline management

#### DevelopmentSprints Map
Manages individual project milestones:
- Sprint budgets and execution plans
- Status tracking (Planning → Review → Funded)
- Deliverable demonstrations

#### InvestorDecisions Map
Records investor participation:
- Stake amounts and confidence votes
- Capital commitments per venture
- Individual decision tracking

## Smart Contract Functions

### Public Functions

#### `pitch-startup-venture`
Allows founders to submit their venture for investor consideration.

**Parameters:**
- `pitch-deck` (string-ascii 100): Concise venture description (min 20 chars)
- `business-strategy` (string-ascii 500): Detailed strategy (min 50 chars)
- `total-capital` (uint): Total funding required (max 20,000 STX)
- `sprint-count` (uint): Number of development milestones (max 10)

**Returns:** New venture ID if successful

**Example Usage:**
```clarity
(contract-call? .ventureforge pitch-startup-venture 
  "Revolutionary AI-powered food delivery platform" 
  "Our strategy focuses on machine learning algorithms to optimize delivery routes and predict customer preferences, targeting urban markets with high smartphone penetration"
  u1000000 
  u4)
```

#### `make-investment-decision`
Enables investors to commit capital and express confidence during due diligence.

**Parameters:**
- `venture-id` (uint): Target venture identifier
- `show-confidence` (bool): Confidence vote (true = confident, false = skeptical)
- `stake-amount` (uint): Investment amount (minimum 0.05 STX)

**Requirements:**
- Must be within due diligence period
- Cannot invest twice in the same venture
- Stakes STX tokens to the contract

#### `plan-development-sprint`
Allows founders to define milestone execution plans.

**Parameters:**
- `venture-id` (uint): Venture identifier
- `sprint-id` (uint): Sprint sequence number
- `sprint-budget` (uint): Required capital for this milestone
- `execution-plan` (string-ascii 200): Detailed implementation plan

**Restrictions:** Only venture founder can call this function

#### `demo-sprint-deliverable`
Founders submit completed milestone deliverables for investor review.

**Parameters:**
- `venture-id` (uint): Venture identifier
- `sprint-id` (uint): Completed sprint number
- `deliverable-demo` (string-ascii 200): Demonstration or proof of completion

**Status Change:** Sprint status moves to "INVESTOR_REVIEW"

#### `release-sprint-capital`
Managing partner releases funds after successful milestone completion.

**Parameters:**
- `venture-id` (uint): Venture identifier
- `sprint-id` (uint): Sprint to fund

**Requirements:**
- Only managing partner can execute
- Transfers sprint budget from contract to founder
- Updates venture status (DEVELOPING → LAUNCHED when all sprints complete)

### Read-Only Functions

#### `get-startup-venture`
Retrieves complete venture information including current status and investor sentiment.

#### `get-development-sprint`
Returns sprint details including budget, execution plan, and deliverable status.

#### `get-investor-decision`
Shows individual investor's stake and confidence vote for a specific venture.

#### `get-investment-outcome`
Calculates current funding decision based on investor consensus:
- **"DUE_DILIGENCE"**: Still accepting investor decisions
- **"BACKED"**: ≥68% confidence threshold met
- **"REJECTED"**: <68% confidence threshold

#### `get-total-ventures`
Returns the total number of ventures pitched on the platform.

## Investment Flow

### Phase 1: Venture Submission
1. Founder calls `pitch-startup-venture` with comprehensive business details
2. System generates unique venture ID and starts due diligence timer
3. Venture enters "DUE_DILIGENCE" status

### Phase 2: Due Diligence (7.5 days)
1. Investors review pitch deck and business strategy
2. Investors call `make-investment-decision` to commit stakes and vote
3. System tracks confidence vs skepticism weighted by stake amounts
4. Multiple investors can participate with different stake levels

### Phase 3: Funding Decision
1. After due diligence period expires, `get-investment-outcome` determines result
2. If ≥68% weighted confidence: venture is "BACKED"
3. If <68% weighted confidence: venture is "REJECTED"
4. Successful ventures can begin development sprint planning

### Phase 4: Development Execution
1. Founder plans each sprint with `plan-development-sprint`
2. Founder executes work and demonstrates deliverables
3. Managing partner reviews and releases capital with `release-sprint-capital`
4. Process repeats until all sprints are completed

## Configuration Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `MIN_INVESTOR_STAKE` | 0.05 STX | Minimum investment to participate |
| `DUE_DILIGENCE_PERIOD` | 720 blocks | ~7.5 days for investor decisions |
| `INVESTOR_THRESHOLD` | 680/1000 | 68% confidence required for backing |
| `MAX_VENTURE_CAPITAL` | 20,000 STX | Maximum capital per venture |
| `MIN_PITCH_LENGTH` | 20 characters | Minimum pitch deck length |
| `MIN_STRATEGY_LENGTH` | 50 characters | Minimum strategy description |

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 800 | `ERR_PARTNER_ONLY` | Function restricted to managing partner |
| 801 | `ERR_INVALID_VENTURE` | Venture ID doesn't exist |
| 802 | `ERR_DUPLICATE_INVESTMENT` | Investor already decided on this venture |
| 803 | `ERR_INSUFFICIENT_STAKE` | Investment below minimum threshold |
| 804 | `ERR_DUE_DILIGENCE_CLOSED` | Decision period has expired |
| 805 | `ERR_INVALID_SPRINT` | Sprint ID out of range |
| 806 | `ERR_VENTURE_NOT_BACKED` | Venture wasn't approved by investors |
| 807 | `ERR_INVALID_CAPITAL_RANGE` | Capital amount outside valid bounds |
| 808 | `ERR_INVALID_SPRINT_COUNT` | Too many sprints (max 10) |
| 809 | `ERR_INVALID_PITCH` | Pitch deck too short |
| 810 | `ERR_INVALID_STRATEGY` | Business strategy insufficient detail |

## Security Features

### Access Control
- **Managing Partner**: Controls capital release and platform operations
- **Founders**: Can only modify their own ventures and sprints
- **Investors**: Can only make decisions during due diligence periods

### Financial Safety
- Stake amounts are immediately transferred to contract escrow
- Capital release requires explicit managing partner approval
- No automatic fund transfers without milestone completion

### Anti-Fraud Measures
- One decision per investor per venture prevents gaming
- Minimum content length requirements ensure quality submissions
- Time-locked due diligence prevents indefinite delays

## Use Cases

### For Startups
- **Early-stage funding** with reduced upfront commitment requirements
- **Milestone accountability** that builds investor confidence over time
- **Transparent feedback** through investor confidence metrics
- **Reduced dilution** compared to traditional VC rounds

### For Investors
- **Risk mitigation** through staged capital deployment
- **Due diligence transparency** with defined evaluation periods
- **Collective intelligence** via weighted consensus decisions
- **Portfolio diversification** with lower minimum investments

### For Ecosystem
- **Democratized access** to startup investment opportunities
- **Reduced information asymmetry** between founders and investors
- **Performance tracking** through milestone completion rates
- **Network effects** as successful ventures attract more participants

## Deployment and Integration

### Prerequisites
- Stacks blockchain node access
- Clarity smart contract deployment tools
- STX tokens for gas fees and investments

### Contract Deployment
1. Deploy contract to Stacks testnet/mainnet
2. Set managing partner address during deployment
3. Verify all constant values match intended configuration
4. Test all functions with small amounts before production use

### Frontend Integration
The contract provides comprehensive read-only functions for building user interfaces:
- Venture browsing and filtering
- Real-time investor sentiment tracking
- Sprint progress monitoring
- Investment portfolio management

## Future Enhancements

### Potential Upgrades
- **Investor reputation tracking** to weight decisions by track record
- **Secondary market** for venture stakes trading
- **Automated milestone verification** using oracles
- **Multi-token support** beyond STX
- **Governance token** for platform parameter adjustment
- **Insurance pools** for additional investor protection

### Scaling Considerations
- Current design supports moderate transaction volumes
- Consider layer-2 solutions for high-frequency operations
- Implement batch operations for gas efficiency
- Add pagination for large venture lists

