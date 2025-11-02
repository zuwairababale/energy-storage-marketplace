
A decentralized platform enabling households to trade battery storage capacity within microgrid networks. This system allows energy prosumers to monetize excess battery capacity while consumers can access distributed storage resources when needed.

## Overview

The Energy Storage Marketplace creates a peer-to-peer battery sharing economy where households with solar panels and battery systems can lease their unused storage capacity to neighbors. This optimizes the utilization of distributed energy resources and provides economic incentives for residential energy storage adoption.

## Core Features

### Battery Capacity Registration
- Households register their battery systems with total capacity (kWh)
- Define available capacity for sharing and minimum reserve requirements
- Set hourly pricing rates for capacity rental
- Update availability and pricing dynamically

### Capacity Booking System
- Users browse available battery capacity in their microgrid
- Book storage capacity for specific time periods (hourly blocks)
- Automated capacity allocation and reservation management
- Real-time availability tracking

### Energy Transfer Tracking
- Record energy deposited into rented capacity
- Monitor energy withdrawal from storage
- Track round-trip efficiency and actual usage
- Enforce capacity limits and booking durations

### Automated Settlement
- Calculate charges based on capacity reserved and energy transferred
- Process payments from renters to storage providers
- Handle security deposits for capacity bookings
- Distribute earnings to battery owners

### Performance Metrics
- Track provider reliability and capacity delivery
- Monitor user payment history and booking patterns
- Calculate system-wide utilization rates
- Generate reputation scores for participants

## Technical Architecture

The smart contract manages:
- Battery system registration and capacity metadata
- Booking schedules and capacity reservations
- Energy transfer ledger and metering data
- Financial settlements and deposit handling
- Provider and renter reputation tracking

## Economic Model

Storage providers earn revenue from:
1. Capacity reservation fees (per kWh-hour)
2. Energy throughput charges
3. Peak demand pricing premiums

Renters benefit from:
- Access to distributed storage without capital investment
- Flexible capacity scaling based on demand
- Competitive pricing through marketplace dynamics

## Use Cases

1. **Solar Surplus Storage**: Store excess solar production in neighbor's batteries during peak generation
2. **Peak Shaving**: Access additional capacity during high-demand periods to reduce grid dependence
3. **Backup Power**: Reserve emergency capacity from multiple sources for resilience
4. **Grid Services**: Aggregate distributed capacity for frequency regulation and demand response
5. **EV Charging Buffer**: Book nearby battery capacity for fast charging without grid strain

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Setup

```bash
# Clone the repository
git clone <repository-url>
cd energy-storage-marketplace

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to local devnet
clarinet integrate
```

## Contract Functions

### Provider Functions
- `register-battery-system`: Register a new battery for capacity sharing
- `update-pricing`: Modify hourly rental rates
- `update-availability`: Change available capacity
- `withdraw-earnings`: Claim accumulated rental income

### Renter Functions
- `book-capacity`: Reserve battery capacity for a time period
- `record-deposit`: Log energy stored in rented capacity
- `record-withdrawal`: Log energy retrieved from storage
- `release-booking`: End capacity reservation and settle payment

### Query Functions
- `get-available-capacity`: View bookable storage in the network
- `get-battery-info`: Retrieve battery system details
- `get-booking-details`: Check reservation status
- `get-provider-stats`: View provider performance metrics

## Security Features

- Deposit requirements prevent capacity squatting
- Capacity overbooking prevention
- Automated refunds for unused reservations
- Access control for energy metering functions
- Time-bound booking enforcement

## Future Enhancements

- Dynamic pricing based on supply/demand
- Integration with IoT metering devices
- Cross-microgrid capacity trading
- Carbon credit tracking for renewable storage
- Battery health degradation compensation

## License

MIT License
