# PioneerFellows

A decentralized research fellowship program built on the Stacks blockchain that enables peer-reviewed funding for academic research through phase-based milestone delivery.

## Overview

PioneerFellows revolutionizes academic research funding by implementing a transparent, community-driven fellowship system. Researchers can submit proposals for multi-phase projects, receive peer reviews from the community, and access funding incrementally as they complete each research phase.

## Key Features

### 🔬 **Research Proposal System**
- Submit comprehensive research proposals with detailed abstracts
- Multi-phase project structure (up to 8 phases)
- Flexible funding amounts up to 8,000 STX per fellowship
- Transparent submission and review process

### 👥 **Community Peer Review**
- Stake-weighted review system (minimum 75 STX contribution)
- Binary endorsement/objection voting mechanism
- 21-day review period for thorough evaluation
- 60% approval threshold for funding decisions

### 💰 **Phase-Based Funding**
- Incremental funding release based on milestone completion
- Evidence-based progress verification
- Program director oversight for quality assurance
- Smart contract-secured fund management

### 🔐 **Decentralized Governance**
- Immutable smart contract execution
- Transparent voting and funding mechanisms
- Community-driven quality control
- No single point of failure

## Technical Specifications

### Smart Contract Constants
- **Minimum Contribution**: 75 STX (for peer review participation)
- **Review Period**: 2,016 blocks (~21 days)
- **Approval Threshold**: 60% (600/1000)
- **Maximum Fellowship Amount**: 8,000 STX
- **Minimum Research Title Length**: 5 characters
- **Minimum Abstract Length**: 15 characters
- **Maximum Phases per Fellowship**: 8

### Core Data Structures

#### Fellowships
```clarity
{
    researcher: principal,
    research-title: (string-ascii 100),
    abstract: (string-ascii 500),
    total-funding: uint,
    phase-count: uint,
    current-phase: uint,
    submission-block: uint,
    review-deadline: uint,
    status: (string-ascii 20),
    total-endorsements: uint,
    total-objections: uint,
    total-review-power: uint
}
```

#### Research Phases
```clarity
{
    funding-amount: uint,
    phase-description: (string-ascii 200),
    status: (string-ascii 20),
    research-evidence: (optional (string-ascii 200))
}
```

#### Peer Reviews
```clarity
{
    contribution: uint,
    endorsement: bool,
    staked-contribution: uint
}
```

## How It Works

### 1. Fellowship Application Process
```clarity
(apply-for-fellowship 
    "AI Ethics in Healthcare" 
    "Research on ethical implications of AI..." 
    u5000000000  ;; 5000 STX
    u3)          ;; 3 phases
```

### 2. Define Research Phases
```clarity
(define-research-phase 
    u1           ;; fellowship-id
    u0           ;; phase-id (0-indexed)
    u2000000000  ;; 2000 STX for this phase
    "Literature review and framework development")
```

### 3. Community Peer Review
```clarity
(submit-peer-review 
    u1           ;; fellowship-id
    true         ;; endorsement (true/false)
    u100000000)  ;; 100 STX stake
```

### 4. Evidence Submission
```clarity
(submit-research-evidence 
    u1           ;; fellowship-id
    u0           ;; phase-id
    "Published paper: https://arxiv.org/...")
```

### 5. Phase Completion Approval
```clarity
(approve-phase-completion 
    u1           ;; fellowship-id
    u0)          ;; phase-id
```

## User Roles

### 🎓 **Researchers**
- Submit fellowship applications with detailed research proposals
- Define phase-based project milestones
- Submit evidence of phase completion
- Receive incremental funding upon milestone approval

### 👨‍🔬 **Peer Reviewers**
- Evaluate research proposals for merit and feasibility
- Stake STX tokens to participate in reviews
- Provide endorsements or objections with economic weight
- Contribute to community-driven quality assurance

### 👨‍💼 **Program Director**
- Oversee phase completion approvals
- Ensure research quality standards
- Release funds for completed milestones
- Maintain program integrity

## Fellowship Lifecycle

### Phase 1: Submission
1. Researcher submits fellowship application
2. System validates proposal requirements
3. 21-day review period begins
4. Fellowship status: `UNDER_REVIEW`

### Phase 2: Community Review
1. Community members stake STX to participate
2. Reviews submitted with endorsement/objection
3. Review power calculated based on stake amount
4. Automatic decision calculation after review period

### Phase 3: Funding Decision
- **FUNDED**: ≥60% endorsement threshold met
- **DECLINED**: <60% endorsement threshold
- **REVIEW_ACTIVE**: Review period still ongoing

### Phase 4: Research Execution
1. Researcher completes phase milestones
2. Evidence submitted for each phase
3. Program director reviews evidence
4. Funds released upon approval

### Phase 5: Completion
- All phases completed successfully
- Final status: `COMPLETED`
- Full funding distributed to researcher

## Error Handling

The contract includes comprehensive error handling:

- `ERR_ACCESS_DENIED`: Unauthorized action attempted
- `ERR_INVALID_FELLOWSHIP`: Fellowship ID doesn't exist
- `ERR_DUPLICATE_REVIEW`: Reviewer already submitted review
- `ERR_INSUFFICIENT_CONTRIBUTION`: Below minimum stake requirement
- `ERR_REVIEW_EXPIRED`: Review period has ended
- `ERR_PHASE_INVALID`: Invalid phase operation
- `ERR_FELLOWSHIP_NOT_FUNDED`: Fellowship wasn't approved
- `ERR_INVALID_FUNDING`: Funding amount out of range
- `ERR_INVALID_PHASE_COUNT`: Phase count out of range (1-8)
- `ERR_INVALID_RESEARCH_TITLE`: Title too short
- `ERR_INVALID_ABSTRACT`: Abstract too short

## Read-Only Functions

### Query Fellowship Information
```clarity
(get-fellowship u1)  ;; Returns fellowship details
```

### Check Research Phase Status
```clarity
(get-research-phase u1 u0)  ;; Returns phase details
```

### View Peer Review
```clarity
(get-peer-review u1 'SP2...)  ;; Returns reviewer's contribution
```

### Check Funding Decision
```clarity
(get-fellowship-decision u1)  ;; Returns FUNDED/DECLINED/REVIEW_ACTIVE
```

## Security Features

### Economic Security
- Stake-based participation prevents spam
- Economic incentives align reviewer interests
- Phase-based funding reduces risk exposure

### Access Control
- Role-based permissions system
- Researcher ownership validation
- Program director authorization checks

### Data Integrity
- Immutable blockchain storage
- Cryptographic transaction verification
- Transparent audit trail

## Getting Started

### For Researchers
1. Prepare comprehensive research proposal
2. Define clear phase milestones
3. Submit application with required details
4. Engage with community during review period

### For Reviewers
1. Acquire minimum 75 STX for participation
2. Evaluate research proposals for merit
3. Submit reviews with appropriate stakes
4. Monitor fellowship progress

### For Program Directors
1. Deploy contract with director privileges
2. Monitor fellowship applications
3. Review phase completion evidence
4. Approve milestone payments

## Future Enhancements

- **Reputation System**: Track reviewer accuracy over time
- **Automated Evidence Verification**: Integration with academic databases
- **Multi-Token Support**: Accept various cryptocurrency contributions
- **Appeal Process**: Allow proposal resubmission with improvements
- **Research Collaboration**: Enable multi-researcher fellowships
