;; PioneerFellows Program (PFP)
;; A decentralized system for managing academic research fellowships with phase-based funding

;; Constants
(define-constant PROGRAM_DIRECTOR tx-sender)
(define-constant MINIMUM_CONTRIBUTION_AMOUNT u75)
(define-constant REVIEW_PERIOD u2016) ;; ~21 days in blocks
(define-constant APPROVAL_THRESHOLD u600) ;; 60.0% represented as 600/1000
(define-constant MAX_FELLOWSHIP_AMOUNT u800000000)
(define-constant MIN_RESEARCH_TITLE_LENGTH u5)
(define-constant MIN_ABSTRACT_LENGTH u15)

;; Error codes
(define-constant ERR_ACCESS_DENIED (err u200))
(define-constant ERR_INVALID_FELLOWSHIP (err u201))
(define-constant ERR_DUPLICATE_REVIEW (err u202))
(define-constant ERR_INSUFFICIENT_CONTRIBUTION (err u203))
(define-constant ERR_REVIEW_EXPIRED (err u204))
(define-constant ERR_PHASE_INVALID (err u205))
(define-constant ERR_FELLOWSHIP_NOT_FUNDED (err u206))
(define-constant ERR_INVALID_FUNDING (err u207))
(define-constant ERR_INVALID_PHASE_COUNT (err u208))
(define-constant ERR_INVALID_RESEARCH_TITLE (err u209))
(define-constant ERR_INVALID_ABSTRACT (err u210))

;; Data Maps and Variables
(define-map Fellowships
    { fellowship-id: uint }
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
)

(define-map ResearchPhases
    { fellowship-id: uint, phase-id: uint }
    {
        funding-amount: uint,
        phase-description: (string-ascii 200),
        status: (string-ascii 20),
        research-evidence: (optional (string-ascii 200))
    }
)

(define-map PeerReviews
    { fellowship-id: uint, reviewer: principal }
    {
        contribution: uint,
        endorsement: bool,
        staked-contribution: uint
    }
)

(define-map ReviewerContributions
    { reviewer: principal }
    { total-contributed: uint }
)

(define-data-var fellowship-counter uint u0)

;; Private functions
(define-private (is-program-director)
    (is-eq tx-sender PROGRAM_DIRECTOR)
)

(define-private (calculate-review-power (contribution-amount uint))
    contribution-amount
)

(define-private (is-valid-fellowship-id (fellowship-id uint))
    (<= fellowship-id (var-get fellowship-counter))
)

(define-private (is-valid-phase-id (phase-id uint) (phase-count uint))
    (< phase-id phase-count)
)

(define-private (is-valid-funding (amount uint))
    (and (> amount u0) (<= amount MAX_FELLOWSHIP_AMOUNT))
)

(define-private (is-valid-research-title (title (string-ascii 100)))
    (>= (len title) MIN_RESEARCH_TITLE_LENGTH)
)

(define-private (is-valid-abstract (abstract (string-ascii 500)))
    (>= (len abstract) MIN_ABSTRACT_LENGTH)
)

(define-private (validate-and-process-review (endorsement-status bool) (review-power uint) (fellowship-data (tuple (total-endorsements uint) (total-objections uint) (total-review-power uint))))
    (let (
        (safe-endorsement (validate-endorsement-bool endorsement-status))
        (current-endorsements (get total-endorsements fellowship-data))
        (current-objections (get total-objections fellowship-data))
        (current-total-power (get total-review-power fellowship-data))
    )
        {
            total-endorsements: (if safe-endorsement 
                (+ current-endorsements review-power)
                current-endorsements
            ),
            total-objections: (if safe-endorsement
                current-objections
                (+ current-objections review-power)
            ),
            total-review-power: (+ current-total-power review-power)
        }
    )
)

(define-private (validate-endorsement-bool (endorsement-status bool))
    (if endorsement-status true false)
)

(define-private (safe-merge-fellowship-reviews (fellowship-map {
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
    }) 
    (review-updates {
        total-endorsements: uint,
        total-objections: uint,
        total-review-power: uint
    }))
    (merge fellowship-map
        {
            total-endorsements: (get total-endorsements review-updates),
            total-objections: (get total-objections review-updates),
            total-review-power: (get total-review-power review-updates)
        }
    )
)

;; Public functions
(define-public (apply-for-fellowship (research-title (string-ascii 100)) 
                                    (abstract (string-ascii 500)) 
                                    (total-funding uint)
                                    (phase-count uint))
    (begin
        (asserts! (is-valid-research-title research-title) ERR_INVALID_RESEARCH_TITLE)
        (asserts! (is-valid-abstract abstract) ERR_INVALID_ABSTRACT)
        (asserts! (is-valid-funding total-funding) ERR_INVALID_FUNDING)
        (asserts! (and (> phase-count u0) (<= phase-count u8)) ERR_INVALID_PHASE_COUNT)
        
        (let ((fellowship-id (+ (var-get fellowship-counter) u1)))
            (map-set Fellowships
                { fellowship-id: fellowship-id }
                {
                    researcher: tx-sender,
                    research-title: research-title,
                    abstract: abstract,
                    total-funding: total-funding,
                    phase-count: phase-count,
                    current-phase: u0,
                    submission-block: stacks-block-height,
                    review-deadline: (+ stacks-block-height REVIEW_PERIOD),
                    status: "UNDER_REVIEW",
                    total-endorsements: u0,
                    total-objections: u0,
                    total-review-power: u0
                }
            )
            (var-set fellowship-counter fellowship-id)
            (ok fellowship-id)
        )
    )
)

(define-public (define-research-phase (fellowship-id uint) 
                                     (phase-id uint)
                                     (funding-amount uint)
                                     (phase-description (string-ascii 200)))
    (begin
        (asserts! (is-valid-abstract phase-description) ERR_INVALID_ABSTRACT)
        (let ((fellowship (unwrap! (map-get? Fellowships {fellowship-id: fellowship-id}) ERR_INVALID_FELLOWSHIP)))
            (asserts! (is-valid-fellowship-id fellowship-id) ERR_INVALID_FELLOWSHIP)
            (asserts! (is-valid-funding funding-amount) ERR_INVALID_FUNDING)
            (asserts! (is-valid-phase-id phase-id (get phase-count fellowship)) ERR_PHASE_INVALID)
            (asserts! (is-eq (get researcher fellowship) tx-sender) ERR_ACCESS_DENIED)
            
            (map-set ResearchPhases
                { fellowship-id: fellowship-id, phase-id: phase-id }
                {
                    funding-amount: funding-amount,
                    phase-description: phase-description,
                    status: "AWAITING",
                    research-evidence: none
                }
            )
            (ok true)
        )
    )
)

(define-public (submit-peer-review (fellowship-id uint) (endorse bool) (contribution-amount uint))
    (let (
        (fellowship (unwrap! (map-get? Fellowships {fellowship-id: fellowship-id}) ERR_INVALID_FELLOWSHIP))
        (current-block stacks-block-height)
        (review-power (calculate-review-power contribution-amount))
        (safe-endorsement (validate-endorsement-bool endorse))
    )
        (asserts! (is-valid-fellowship-id fellowship-id) ERR_INVALID_FELLOWSHIP)
        (asserts! (>= contribution-amount MINIMUM_CONTRIBUTION_AMOUNT) ERR_INSUFFICIENT_CONTRIBUTION)
        (asserts! (<= current-block (get review-deadline fellowship)) ERR_REVIEW_EXPIRED)
        (asserts! (is-none (map-get? PeerReviews {fellowship-id: fellowship-id, reviewer: tx-sender})) ERR_DUPLICATE_REVIEW)
        
        (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
        
        (map-set PeerReviews
            {fellowship-id: fellowship-id, reviewer: tx-sender}
            {
                contribution: contribution-amount,
                endorsement: safe-endorsement,
                staked-contribution: contribution-amount
            }
        )
        
        (let (
            (updated-reviews (validate-and-process-review 
                safe-endorsement
                review-power
                {
                    total-endorsements: (get total-endorsements fellowship),
                    total-objections: (get total-objections fellowship),
                    total-review-power: (get total-review-power fellowship)
                }
            ))
        )
            (map-set Fellowships
                {fellowship-id: fellowship-id}
                (safe-merge-fellowship-reviews fellowship updated-reviews)
            )
            (ok true)
        )
    )
)

(define-public (submit-research-evidence 
    (fellowship-id uint)
    (phase-id uint)
    (evidence (string-ascii 200)))
    
    (let (
        (fellowship (unwrap! (map-get? Fellowships {fellowship-id: fellowship-id}) ERR_INVALID_FELLOWSHIP))
        (phase (unwrap! (map-get? ResearchPhases {fellowship-id: fellowship-id, phase-id: phase-id}) ERR_PHASE_INVALID))
    )
        (asserts! (is-valid-fellowship-id fellowship-id) ERR_INVALID_FELLOWSHIP)
        (asserts! (is-valid-phase-id phase-id (get phase-count fellowship)) ERR_PHASE_INVALID)
        (asserts! (is-eq (get researcher fellowship) tx-sender) ERR_ACCESS_DENIED)
        (asserts! (is-eq phase-id (get current-phase fellowship)) ERR_PHASE_INVALID)
        
        (map-set ResearchPhases
            {fellowship-id: fellowship-id, phase-id: phase-id}
            (merge phase
                {
                    status: "UNDER_EVALUATION",
                    research-evidence: (some evidence)
                }
            )
        )
        (ok true)
    )
)

(define-public (approve-phase-completion (fellowship-id uint) (phase-id uint))
    (let (
        (fellowship (unwrap! (map-get? Fellowships {fellowship-id: fellowship-id}) ERR_INVALID_FELLOWSHIP))
        (phase (unwrap! (map-get? ResearchPhases {fellowship-id: fellowship-id, phase-id: phase-id}) ERR_PHASE_INVALID))
    )
        (asserts! (is-valid-fellowship-id fellowship-id) ERR_INVALID_FELLOWSHIP)
        (asserts! (is-valid-phase-id phase-id (get phase-count fellowship)) ERR_PHASE_INVALID)
        (asserts! (is-program-director) ERR_ACCESS_DENIED)
        
        (try! (as-contract (stx-transfer? (get funding-amount phase) tx-sender (get researcher fellowship))))
        
        (map-set ResearchPhases
            {fellowship-id: fellowship-id, phase-id: phase-id}
            (merge phase {status: "COMPLETED"})
        )
        
        (map-set Fellowships
            {fellowship-id: fellowship-id}
            (merge fellowship
                {
                    current-phase: (+ phase-id u1),
                    status: (if (>= (+ phase-id u1) (get phase-count fellowship))
                        "COMPLETED"
                        "UNDER_REVIEW"
                    )
                }
            )
        )
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-fellowship (fellowship-id uint))
    (map-get? Fellowships {fellowship-id: fellowship-id})
)

(define-read-only (get-research-phase (fellowship-id uint) (phase-id uint))
    (map-get? ResearchPhases {fellowship-id: fellowship-id, phase-id: phase-id})
)

(define-read-only (get-peer-review (fellowship-id uint) (reviewer principal))
    (map-get? PeerReviews {fellowship-id: fellowship-id, reviewer: reviewer})
)

(define-read-only (get-fellowship-decision (fellowship-id uint))
    (let ((fellowship (unwrap! (map-get? Fellowships {fellowship-id: fellowship-id}) ERR_INVALID_FELLOWSHIP)))
        (asserts! (is-valid-fellowship-id fellowship-id) ERR_INVALID_FELLOWSHIP)
        (if (>= stacks-block-height (get review-deadline fellowship))
            (let (
                (total-reviews (get total-review-power fellowship))
                (endorsements (get total-endorsements fellowship))
            )
                (if (and
                    (> total-reviews u0)
                    (>= (* endorsements u1000) (* total-reviews APPROVAL_THRESHOLD))
                )
                    (ok "FUNDED")
                    (ok "DECLINED")
                )
            )
            (ok "REVIEW_ACTIVE")
        )
    )
)