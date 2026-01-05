
## Overview

SnapDAO is a decentralized autonomous organization built on the Stacks blockchain that enables photographers to tokenize their images as NFTs and manage licensing rights through a transparent, on-chain governance system. The platform allows creators to mint photography NFTs, set licensing terms, transfer rights, and earn royalties from licensed usage.

## Core Features

### NFT Photography Minting
- Photographers can mint their images as unique NFTs with embedded metadata
- Each NFT represents ownership and original rights to a photograph
- Metadata includes photographer details, creation timestamp, and image URI

### Licensing Management
- Multiple license types: Commercial, Editorial, Personal Use
- Flexible duration-based licensing (block height expiration)
- Price customization per license type
- Automatic license verification and validation

### Rights Transfer & Royalty System
- Primary sales from photographer to initial buyers
- Secondary market transfers with configurable royalty percentages
- Automatic royalty distribution to original creators
- Complete ownership transfer capabilities

### DAO Governance
- Token-weighted voting system for platform decisions
- Proposal creation for licensing policy changes
- Member participation in governance decisions
- Transparent voting records on-chain

### Revenue Tracking
- Comprehensive earnings tracking for photographers
- Accumulated royalties from all sales
- License revenue monitoring
- Per-NFT revenue analytics

## Technical Architecture

### Data Structures

**NFT Metadata**
- Token ID (unique identifier)
- Photographer principal address
- Image URI (off-chain storage reference)
- Minting timestamp
- Current owner

**License Records**
- License ID and associated token ID
- Licensee principal address
- License type and expiration block
- Active status and purchase price

**Governance Proposals**
- Proposal ID and creator
- Description and voting period
- Vote tallies (for/against)
- Execution status

## Smart Contract Functions

### Photography NFT Operations
- `mint-photo-nft`: Create new photography NFT
- `transfer-photo-nft`: Transfer ownership between addresses
- `get-nft-owner`: Query current owner
- `get-nft-metadata`: Retrieve complete NFT information

### Licensing Operations
- `create-license`: Establish new licensing agreement
- `purchase-license`: Buy license for specific NFT
- `verify-license`: Check license validity and status
- `revoke-license`: Cancel existing license (owner only)

### Financial Operations
- `set-license-price`: Configure pricing per license type
- `withdraw-earnings`: Claim accumulated revenue
- `get-photographer-earnings`: View total earnings
- `calculate-royalty`: Compute secondary sale royalties

### Governance Operations
- `create-proposal`: Submit new DAO proposal
- `vote-on-proposal`: Cast vote on active proposal
- `execute-proposal`: Implement passed proposals
- `get-proposal-status`: Check proposal details

## Usage Guidelines

### For Photographers
1. Mint your photograph as an NFT using `mint-photo-nft`
2. Set licensing prices for different usage types
3. Monitor license purchases and earnings
4. Participate in DAO governance decisions

### For Licensees
1. Browse available photography NFTs
2. Purchase appropriate license type for intended use
3. Verify license status before usage
4. Respect license terms and expiration dates

### For Collectors
1. Purchase NFTs for ownership and investment
2. Benefit from royalty structures on resales
3. Transfer NFTs while preserving creator royalties
4. Engage in platform governance

## Security Considerations

- All ownership changes are validated on-chain
- License verification prevents unauthorized usage
- Royalty calculations are automated and immutable
- Only authorized parties can modify their own assets
- DAO proposals require community consensus

## License Types

- **Commercial**: For advertising, marketing, and business use
- **Editorial**: For news, education, and commentary
- **Personal**: For individual, non-commercial purposes

## Economic Model

- Primary sales: 100% to photographer
- Secondary sales: Configurable royalty (default 10%) to original creator
- License fees: Direct payment to current NFT owner
- DAO treasury: Optional platform fee for governance fund

## Future Enhancements

- Multi-photographer collaborative NFTs
- Fractional ownership capabilities
- Automated usage detection and enforcement
- Integration with decentralized storage solutions
- Cross-chain licensing verification

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet configured
- Basic understanding of Clarity smart contracts

### Development Setup
```bash
clarinet check
clarinet test
clarinet console
```

### Deployment
```bash
clarinet deploy
```

## Contract Testing

Run comprehensive tests to verify all functionality:
```bash
clarinet test
```

## Contributing

SnapDAO welcomes contributions from the community. Please submit proposals through the DAO governance system for significant changes.

## License

This smart contract is released under the MIT License.

## Support

For questions and support, please open an issue in the project repository or participate in DAO governance discussions.
