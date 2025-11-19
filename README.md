# EquityStream

## Smart contract - a production-ready token vesting platform for STX that allows projects to create fair, transparent, and automated vesting schedules for team members, investors, and advisors.

## 🌟 Key Features

**1. Flexible Vesting Schedules**
- Customizable start blocks, cliff periods, and vesting durations
- Linear vesting calculation based on block height
- Support for multiple beneficiaries

**2. Security & Access Control**
- Role-based permissions (owner & authorized managers)
- Emergency pause functionality
- Revocation capabilities for compromised schedules

**3. Production-Ready Functions**
- `create-vesting-schedule`: Set up new vesting agreements
- `release-tokens`: Allow beneficiaries to claim vested tokens
- `calculate-vested-amount`: Real-time vesting calculations
- `revoke-vesting`: Emergency revocation for security
- `update-vesting-schedule`: Modify existing schedules

**4. Optimizations**
- Efficient block-based time tracking (no timestamp vulnerabilities)
- Gas-optimized calculations
- Minimal storage footprint

**5. Error Handling**
- 11 distinct error codes for precise debugging
- Comprehensive input validation
- Protection against common attack vectors
