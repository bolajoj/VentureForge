;; VentureForge
;; A decentralized startup incubation platform with milestone-based investment and investor consensus

;; Constants (calibrated for startup ecosystem)
(define-constant MANAGING_PARTNER tx-sender)
(define-constant MIN_INVESTOR_STAKE u50000) ;; 0.05 STX minimum investment
(define-constant DUE_DILIGENCE_PERIOD u720) ;; ~7.5 days in blocks
(define-constant INVESTOR_THRESHOLD u680) ;; 68.0% represented as 680/1000
(define-constant MAX_VENTURE_CAPITAL u2000000000) ;; 20,000 STX maximum
(define-constant MIN_PITCH_LENGTH u20)
(define-constant MIN_STRATEGY_LENGTH u50)

;; Error codes (startup platform specific)
(define-constant ERR_PARTNER_ONLY (err u800))
(define-constant ERR_INVALID_VENTURE (err u801))
(define-constant ERR_DUPLICATE_INVESTMENT (err u802))
(define-constant ERR_INSUFFICIENT_STAKE (err u803))
(define-constant ERR_DUE_DILIGENCE_CLOSED (err u804))
(define-constant ERR_INVALID_SPRINT (err u805))
(define-constant ERR_VENTURE_NOT_BACKED (err u806))
(define-constant ERR_INVALID_CAPITAL_RANGE (err u807))
(define-constant ERR_INVALID_SPRINT_COUNT (err u808))
(define-constant ERR_INVALID_PITCH (err u809))
(define-constant ERR_INVALID_STRATEGY (err u810))

;; Data Maps and Variables
(define-map StartupVentures
    { venture-id: uint }
    {
        founder: principal,
        pitch-deck: (string-ascii 100),
        business-strategy: (string-ascii 500),
        total-capital: uint,
        sprint-count: uint,
        current-sprint: uint,
        pitch-block-height: uint,
        diligence-deadline: uint,
        status: (string-ascii 20),
        total-confidence: uint,
        total-skepticism: uint,
        total-investor-weight: uint
    }
)

(define-map DevelopmentSprints
    { venture-id: uint, sprint-id: uint }
    {
        sprint-budget: uint,
        execution-plan: (string-ascii 200),
        status: (string-ascii 20),
        deliverable-demo: (optional (string-ascii 200))
    }
)

(define-map InvestorDecisions
    { venture-id: uint, investor: principal }
    {
        stake-amount: uint,
        shows-confidence: bool,
        committed-capital: uint
    }
)

(define-map InvestorCommitments
    { investor: principal }
    { total-committed: uint }
)

(define-data-var venture-counter uint u0)

;; Helper function to get current burn block height
(define-private (current-block-height)
    burn-block-height
)

;; Private functions
(define-private (is-partner)
    (is-eq tx-sender MANAGING_PARTNER)
)

(define-private (calculate-investor-weight (stake-amount uint))
    ;; Direct-proportional investor weight (can be enhanced with track record later)
    stake-amount
)

(define-private (is-valid-venture-id (venture-id uint))
    (and (> venture-id u0) (<= venture-id (var-get venture-counter)))
)

(define-private (is-valid-sprint-id (sprint-id uint) (sprint-count uint))
    (< sprint-id sprint-count)
)

(define-private (is-valid-capital-range (amount uint))
    (and (> amount u0) (<= amount MAX_VENTURE_CAPITAL))
)

(define-private (validate-pitch-deck (pitch (string-ascii 100)))
    (>= (len pitch) MIN_PITCH_LENGTH)
)

(define-private (validate-business-strategy (strategy (string-ascii 500)))
    (>= (len strategy) MIN_STRATEGY_LENGTH)
)

(define-private (validate-confidence (shows-confidence bool))
    (if shows-confidence true false)
)

(define-private (update-decision-tallies (shows-confidence bool) (weight uint) (venture-data (tuple (total-confidence uint) (total-skepticism uint) (total-investor-weight uint))))
    (let (
        (valid-confidence (validate-confidence shows-confidence))
        (current-confidence (get total-confidence venture-data))
        (current-skepticism (get total-skepticism venture-data))
        (current-weight (get total-investor-weight venture-data))
    )
        {
            total-confidence: (if valid-confidence (+ current-confidence weight) current-confidence),
            total-skepticism: (if valid-confidence current-skepticism (+ current-skepticism weight)),
            total-investor-weight: (+ current-weight weight)
        }
    )
)

(define-private (merge-venture-data (venture {
        founder: principal,
        pitch-deck: (string-ascii 100),
        business-strategy: (string-ascii 500),
        total-capital: uint,
        sprint-count: uint,
        current-sprint: uint,
        pitch-block-height: uint,
        diligence-deadline: uint,
        status: (string-ascii 20),
        total-confidence: uint,
        total-skepticism: uint,
        total-investor-weight: uint
    })
    (decision-updates {
        total-confidence: uint,
        total-skepticism: uint,
        total-investor-weight: uint
    }))
    (merge venture
        {
            total-confidence: (get total-confidence decision-updates),
            total-skepticism: (get total-skepticism decision-updates),
            total-investor-weight: (get total-investor-weight decision-updates)
        }
    )
)

;; Public entrypoints

(define-public (pitch-startup-venture (pitch-deck (string-ascii 100))
                                      (business-strategy (string-ascii 500))
                                      (total-capital uint)
                                      (sprint-count uint))
    (begin
        (asserts! (validate-pitch-deck pitch-deck) ERR_INVALID_PITCH)
        (asserts! (validate-business-strategy business-strategy) ERR_INVALID_STRATEGY)
        (asserts! (is-valid-capital-range total-capital) ERR_INVALID_CAPITAL_RANGE)
        (asserts! (and (> sprint-count u0) (<= sprint-count u10)) ERR_INVALID_SPRINT_COUNT)

        (let (
              (new-venture-id (+ (var-get venture-counter) u1))
              (current-height (current-block-height))
        )
            (map-set StartupVentures
                { venture-id: new-venture-id }
                {
                    founder: tx-sender,
                    pitch-deck: pitch-deck,
                    business-strategy: business-strategy,
                    total-capital: total-capital,
                    sprint-count: sprint-count,
                    current-sprint: u0,
                    pitch-block-height: current-height,
                    diligence-deadline: (+ current-height DUE_DILIGENCE_PERIOD),
                    status: "DUE_DILIGENCE",
                    total-confidence: u0,
                    total-skepticism: u0,
                    total-investor-weight: u0
                }
            )
            (var-set venture-counter new-venture-id)
            (ok new-venture-id)
        )
    )
)

(define-public (plan-development-sprint (venture-id uint)
                                        (sprint-id uint)
                                        (sprint-budget uint)
                                        (execution-plan (string-ascii 200)))
    (begin
        (asserts! (>= (len execution-plan) MIN_STRATEGY_LENGTH) ERR_INVALID_STRATEGY)
        (let ((venture (unwrap! (map-get? StartupVentures {venture-id: venture-id}) ERR_INVALID_VENTURE)))
            (asserts! (is-valid-venture-id venture-id) ERR_INVALID_VENTURE)
            (asserts! (is-valid-capital-range sprint-budget) ERR_INVALID_CAPITAL_RANGE)
            (asserts! (is-valid-sprint-id sprint-id (get sprint-count venture)) ERR_INVALID_SPRINT)
            (asserts! (is-eq (get founder venture) tx-sender) ERR_PARTNER_ONLY)

            (map-set DevelopmentSprints
                { venture-id: venture-id, sprint-id: sprint-id }
                {
                    sprint-budget: sprint-budget,
                    execution-plan: execution-plan,
                    status: "PLANNING",
                    deliverable-demo: none
                }
            )
            (ok true)
        )
    )
)

(define-public (make-investment-decision (venture-id uint) (show-confidence bool) (stake-amount uint))
    (let (
        (venture (unwrap! (map-get? StartupVentures {venture-id: venture-id}) ERR_INVALID_VENTURE))
        (current-height (current-block-height))
        (investor-weight (calculate-investor-weight stake-amount))
        (validated-confidence (validate-confidence show-confidence))
    )
        (asserts! (is-valid-venture-id venture-id) ERR_INVALID_VENTURE)
        (asserts! (>= stake-amount MIN_INVESTOR_STAKE) ERR_INSUFFICIENT_STAKE)
        (asserts! (<= current-height (get diligence-deadline venture)) ERR_DUE_DILIGENCE_CLOSED)
        (asserts! (is-none (map-get? InvestorDecisions {venture-id: venture-id, investor: tx-sender})) ERR_DUPLICATE_INVESTMENT)

        (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))

        (map-set InvestorDecisions
            {venture-id: venture-id, investor: tx-sender}
            {
                stake-amount: stake-amount,
                shows-confidence: validated-confidence,
                committed-capital: stake-amount
            }
        )

        (let (
            (updated-tallies (update-decision-tallies
                validated-confidence
                investor-weight
                {
                    total-confidence: (get total-confidence venture),
                    total-skepticism: (get total-skepticism venture),
                    total-investor-weight: (get total-investor-weight venture)
                }
            ))
        )
            (map-set StartupVentures
                {venture-id: venture-id}
                (merge-venture-data venture updated-tallies)
            )
            (ok true)
        )
    )
)

(define-public (demo-sprint-deliverable (venture-id uint) (sprint-id uint) (deliverable-demo (string-ascii 200)))
    (let (
        (venture (unwrap! (map-get? StartupVentures {venture-id: venture-id}) ERR_INVALID_VENTURE))
        (sprint (unwrap! (map-get? DevelopmentSprints {venture-id: venture-id, sprint-id: sprint-id}) ERR_INVALID_SPRINT))
    )
        (asserts! (is-valid-venture-id venture-id) ERR_INVALID_VENTURE)
        (asserts! (is-valid-sprint-id sprint-id (get sprint-count venture)) ERR_INVALID_SPRINT)
        (asserts! (is-eq (get founder venture) tx-sender) ERR_PARTNER_ONLY)
        (asserts! (is-eq sprint-id (get current-sprint venture)) ERR_INVALID_SPRINT)

        (map-set DevelopmentSprints
            {venture-id: venture-id, sprint-id: sprint-id}
            (merge sprint
                {
                    status: "INVESTOR_REVIEW",
                    deliverable-demo: (some deliverable-demo)
                }
            )
        )
        (ok true)
    )
)

(define-public (release-sprint-capital (venture-id uint) (sprint-id uint))
    (let (
        (venture (unwrap! (map-get? StartupVentures {venture-id: venture-id}) ERR_INVALID_VENTURE))
        (sprint (unwrap! (map-get? DevelopmentSprints {venture-id: venture-id, sprint-id: sprint-id}) ERR_INVALID_SPRINT))
    )
        (asserts! (is-valid-venture-id venture-id) ERR_INVALID_VENTURE)
        (asserts! (is-valid-sprint-id sprint-id (get sprint-count venture)) ERR_INVALID_SPRINT)
        (asserts! (is-partner) ERR_PARTNER_ONLY)

        (try! (as-contract (stx-transfer? (get sprint-budget sprint) tx-sender (get founder venture))))

        (map-set DevelopmentSprints
            {venture-id: venture-id, sprint-id: sprint-id}
            (merge sprint {status: "FUNDED"})
        )

        (map-set StartupVentures
            {venture-id: venture-id}
            (merge venture
                {
                    current-sprint: (+ sprint-id u1),
                    status: (if (>= (+ sprint-id u1) (get sprint-count venture))
                        "LAUNCHED"
                        "DEVELOPING"
                    )
                }
            )
        )
        (ok true)
    )
)

;; Read-only view functions
(define-read-only (get-startup-venture (venture-id uint))
    (map-get? StartupVentures {venture-id: venture-id})
)

(define-read-only (get-development-sprint (venture-id uint) (sprint-id uint))
    (map-get? DevelopmentSprints {venture-id: venture-id, sprint-id: sprint-id})
)

(define-read-only (get-investor-decision (venture-id uint) (investor principal))
    (map-get? InvestorDecisions {venture-id: venture-id, investor: investor})
)

(define-read-only (get-investment-outcome (venture-id uint))
    (let ((venture (unwrap! (map-get? StartupVentures {venture-id: venture-id}) ERR_INVALID_VENTURE))
          (current-height (current-block-height)))
        (asserts! (is-valid-venture-id venture-id) ERR_INVALID_VENTURE)
        (if (>= current-height (get diligence-deadline venture))
            (let (
                (total-weight (get total-investor-weight venture))
                (confidence (get total-confidence venture))
            )
                (if (and
                    (> total-weight u0)
                    (>= (* confidence u1000) (* total-weight INVESTOR_THRESHOLD))
                )
                    (ok "BACKED")
                    (ok "REJECTED")
                )
            )
            (ok "DUE_DILIGENCE")
        )
    )
)

(define-read-only (get-total-ventures)
    (var-get venture-counter)
)

(define-read-only (get-investor-commitments (investor principal))
    (default-to { total-committed: u0 } (map-get? InvestorCommitments { investor: investor }))
)