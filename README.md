
A blockchain-based donation tracking system that brings full transparency to church financial operations. This smart contract allows congregations to monitor in real-time how their contributions are being allocated and spent across various ministry programs and operational expenses.

## Overview

The Church Transparency Ledger provides an immutable, public record of all donations received and their subsequent usage. Church administrators can record donations, allocate funds to specific programs, and track expenditures while congregation members can verify how their contributions are being utilized.

## Core Features

### Donation Management
- Record incoming donations with donor information (optional anonymity)
- Track donation amounts and timestamps
- Assign unique identifiers to each donation
- Support for both named and anonymous giving

### Fund Allocation
- Create and manage multiple ministry programs and expense categories
- Allocate donated funds to specific programs
- Track available balances per program
- Maintain historical allocation records

### Expenditure Tracking
- Record all spending from allocated funds
- Attach descriptions and justifications to expenditures
- Link expenses back to specific programs and original donations
- Timestamp all financial activities

### Transparency Features
- Public ledger accessible to all congregation members
- Real-time balance updates
- Complete audit trail of fund movements
- Monthly and annual reporting capabilities

## Administrative Controls

- Role-based access: admins, treasurers, and public viewers
- Multi-signature approval requirements for large expenditures
- Authority to create new program categories
- Emergency pause functionality for security

## Use Cases

- **Weekly Offerings**: Track Sunday service collections and their allocation
- **Special Campaigns**: Monitor building fund or missionary support campaigns
- **Program Funding**: Separate tracking for youth ministry, outreach, operations
- **Annual Budgets**: Verify budget adherence and spending patterns
- **Donor Confidence**: Provide transparency that builds trust and encourages giving

## Technical Details

Built with Clarity smart contract language on the Stacks blockchain, ensuring immutability, transparency, and verifiable trust without requiring intermediaries.

## Getting Started

1. Deploy the contract to Stacks blockchain
2. Initialize with church administrator addresses
3. Create program categories for fund allocation
4. Begin recording donations and tracking usage
5. Share public read functions with congregation for verification

## Security Considerations

- Only authorized admins can record donations and expenditures
- All fund movements are permanently recorded
- No deletion or modification of historical records
- Public visibility ensures accountability
