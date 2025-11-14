
A blockchain-based agricultural insurance platform that provides parametric coverage for farmers against adverse weather conditions and crop failures. The system leverages oracle data to automatically trigger payouts when predefined weather thresholds are breached.

## Overview

This smart contract enables farmers to purchase affordable micro-insurance policies tailored to their specific crops and geographical locations. When weather conditions (rainfall, temperature, drought indices) fall outside safe ranges, the contract automatically processes claims and distributes compensation without requiring manual intervention.

## Core Features

### Policy Management
- Farmers can purchase insurance policies by specifying crop type, location, coverage amount, and season duration
- Policies are uniquely identified and tracked on-chain
- Multiple coverage types: drought protection, excess rainfall, temperature extremes, and comprehensive coverage
- Premium calculation based on coverage amount, duration, and risk factors

### Oracle Integration
- Weather data submission by authorized oracle providers
- Data validation and timestamping for each weather report
- Support for multiple data types: rainfall measurements, temperature readings, drought indices
- Oracle reputation tracking to ensure data quality

### Automated Claims Processing
- Claims are filed by policyholders when they experience adverse conditions
- Contract automatically verifies claims against oracle data
- Instant payout approval when conditions match policy terms
- Claim history maintained for transparency and auditing

### Administrative Controls
- Contract owner can authorize and revoke oracle providers
- Emergency pause functionality for critical situations
- Fee collection for platform sustainability
- Adjustable parameters for coverage limits and premium rates

## Contract Structure

### Data Maps
- `policies`: Stores all active and expired insurance policies
- `claims`: Tracks all filed claims and their statuses
- `weather-data`: Historical weather records from oracles
- `oracle-providers`: Authorized data providers and their reputation scores
- `policy-counter` & `claim-counter`: Unique identifier generators

### Public Functions

**For Farmers:**
- `purchase-policy`: Buy a new insurance policy
- `file-claim`: Submit a claim for adverse weather conditions
- `get-policy-details`: View policy information
- `check-policy-status`: Verify if policy is active

**For Oracles:**
- `submit-weather-data`: Report weather measurements
- `update-weather-data`: Correct previously submitted data

**For Administrators:**
- `authorize-oracle`: Add trusted data providers
- `revoke-oracle`: Remove compromised oracles
- `pause-contract`: Emergency stop functionality
- `resume-contract`: Restore contract operations
- `collect-fees`: Withdraw accumulated platform fees

### Read-Only Functions
- `get-claim-status`: Check claim processing status
- `get-weather-history`: Retrieve historical weather data
- `calculate-premium`: Estimate policy cost before purchase
- `is-oracle-authorized`: Verify oracle credentials
- `get-contract-stats`: View platform metrics

## Policy Coverage Types

1. **Drought Protection (u1)**: Covers inadequate rainfall during growing season
2. **Flood Protection (u2)**: Covers excessive rainfall damage
3. **Temperature Extremes (u3)**: Covers frost or heat damage
4. **Comprehensive (u4)**: All-weather protection

## Premium Calculation

Premiums are calculated using the formula:
```
base-premium = (coverage-amount * duration) / 1000
risk-adjusted-premium = base-premium * coverage-type-multiplier
final-premium = risk-adjusted-premium * 105 / 100 (includes 5% platform fee)
```

## Claim Validation

Claims are approved when:
- Policy is active and within coverage period
- Weather data from authorized oracle confirms adverse conditions
- Claim hasn't been previously processed
- Oracle data timestamp falls within policy duration

## Usage Example

1. Farmer purchases a drought protection policy for 1000 STX coverage
2. Oracle submits rainfall data showing below-threshold precipitation
3. Farmer files a claim referencing the weather data
4. Contract validates claim against policy terms and oracle data
5. Automatic payout of coverage amount to farmer's wallet

## Security Features

- Only authorized oracles can submit weather data
- Contract pause mechanism for emergency situations
- Claim validation prevents double-payouts
- Policy expiration enforcement
- Owner-only administrative functions

## Technical Requirements

- Clarity smart contract language
- Clarinet development environment
- Oracle data feed integration
- Minimum policy duration: 30 days
- Maximum coverage per policy: 10,000 STX

## Development

Built using Clarinet CLI with focus on:
- Clean, readable code structure
- Comprehensive error handling
- Gas-efficient operations
- Transparent parametric insurance logic

## Future Enhancements

- Multi-oracle consensus for increased reliability
- Satellite imagery integration for crop health monitoring
- Yield-based insurance products
- Cross-border policy support
- Reinsurance pool for large-scale disasters
