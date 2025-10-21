# Smart Contracts for Decentralised Music Streaming Platform

## Overview

This pull request implements the core smart contracts for a revolutionary decentralised music streaming platform built on the Stacks blockchain. The platform empowers artists with democratic governance, fair revenue sharing, and direct fan engagement while promoting diverse content discovery.

## Features Implemented

### 🎭 Artist Governance Contract (`artist-governance.clar`)

**Core Functionality:**
- **Artist Registration System**: Complete onboarding with profile management and verification tracking
- **Democratic Governance**: Proposal submission and weighted voting system for platform policies
- **Direct Fan Funding**: Transparent tip system with automatic platform fee calculation
- **Event Management**: Integrated concert and event coordination with ticket tracking
- **Artist Collaboration**: Framework for cross-artist projects and revenue splitting

**Key Functions:**
- `register-artist`: Register new artists with bio and profile information
- `submit-proposal`: Create governance proposals with voting periods
- `vote-on-proposal`: Weighted voting based on reputation and funding history
- `fund-artist`: Direct fan-to-artist funding with platform fee handling
- `create-event`: Event listings with venue, pricing, and capacity management
- `collaborate-request`: Initiate artist collaborations with revenue split terms

### 🎵 Music Discovery Contract (`music-discovery.clar`)

**Core Functionality:**
- **Fair Discovery Algorithm**: Promotes diverse content over purely popular tracks
- **Community Playlist System**: Collaborative playlist creation with permission controls
- **Content Rating Engine**: Community-driven rating system affecting discovery weight
- **Licensing Framework**: Rights management with automated royalty distribution
- **Analytics Integration**: Track engagement metrics for artist development

**Key Functions:**
- `upload-track`: Register music with metadata and pricing
- `create-playlist`: Community-driven playlist curation
- `rate-content`: Rating system that influences discovery algorithms
- `license-track`: Automated licensing with royalty split configuration
- `promote-diverse-content`: Boost underrepresented genres and artists
- `distribute-royalties`: Automated royalty payments with platform fee handling

## Technical Implementation

### Smart Contract Architecture
- **Languages**: Clarity smart contracts
- **Blockchain**: Stacks Network
- **Testing**: Clarinet framework with TypeScript tests
- **Code Quality**: All contracts pass `clarinet check` validation

### Data Structures
- **Artist Management**: Comprehensive artist profiles with reputation scoring
- **Governance System**: Proposal tracking with weighted voting mechanisms  
- **Content Management**: Track metadata with diversity scoring algorithms
- **Financial Tracking**: Transparent funding and royalty distribution records

### Key Innovations
- **Diversity Scoring**: Algorithm promoting underrepresented genres (indie, experimental, world music)
- **Weighted Voting**: Reputation and funding-based governance participation
- **Community Curation**: Collaborative playlist creation with permission systems
- **Fair Revenue Model**: Transparent platform fees with direct artist payments

## Code Quality & Testing

- ✅ **Syntax Validation**: All contracts pass `clarinet check`
- ✅ **Error Handling**: Comprehensive error codes and validation
- ✅ **Security**: Proper access controls and fund transfer validation
- ✅ **Documentation**: Extensive inline comments and function descriptions

## Contract Statistics

### Artist Governance Contract
- **Lines of Code**: 366 lines
- **Public Functions**: 7 functions
- **Data Maps**: 6 comprehensive data structures
- **Error Handling**: 7 specific error types

### Music Discovery Contract  
- **Lines of Code**: 449 lines
- **Public Functions**: 8 functions
- **Data Maps**: 8 comprehensive data structures
- **Error Handling**: 7 specific error types

## Platform Economics

- **Platform Fee**: 2.5% on artist funding, 5% on royalties
- **Minimum Track Price**: 0.1 STX
- **Voting Weight**: Based on reputation score + funding history
- **Discovery Boost**: 1.5x multiplier for diverse content

## Future Enhancements

- Integration with IPFS for decentralised music storage
- Advanced analytics dashboard for artists
- Multi-token support for different payment methods
- Cross-chain compatibility for broader adoption
- Mobile SDK for artist and fan applications

## Testing Instructions

```bash
# Install dependencies
npm install

# Validate contracts
clarinet check

# Run tests
npm test

# Deploy to testnet
clarinet publish --testnet
```

## Contract Addresses

*Contracts will be deployed to testnet after PR approval*

---

**Impact**: This implementation provides the foundation for a truly decentralised music streaming platform that prioritises artist empowerment, fair discovery, and community governance. The smart contracts enable transparent operations while maintaining the flexibility needed for a dynamic music ecosystem.
