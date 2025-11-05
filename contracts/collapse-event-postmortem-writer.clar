;; Collapse Event Postmortem Writer
;; Auto-generates a reflective memo when the stack topples after 'just one more improvement'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-recorded (err u204))

;; Severity levels
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-major u3)
(define-constant severity-critical u4)

;; Collapse types
(define-constant type-overload u1)
(define-constant type-burnout u2)
(define-constant type-time-pressure u3)
(define-constant type-complexity u4)
(define-constant type-motivation-loss u5)

;; Data Variables
(define-data-var next-collapse-id uint u1)
(define-data-var total-collapses uint u0)
(define-data-var global-recovery-rate uint u75)

;; Data Maps
(define-map collapse-events
    uint
    {
        user: principal,
        timestamp: uint,
        trigger-habit: (string-ascii 50),
        stack-size: uint,
        total-time-commitment: uint,
        average-difficulty: uint,
        severity: uint,
        collapse-type: uint,
        days-since-start: uint
    }
)

(define-map postmortem-memos
    uint
    {
        collapse-id: uint,
        primary-cause: (string-ascii 100),
        contributing-factors: (string-ascii 200),
        lessons-learned: (string-ascii 200),
        recovery-recommendations: (string-ascii 200),
        estimated-recovery-days: uint,
        memo-generated-at: uint
    }
)

(define-map user-collapse-history
    principal
    {
        total-collapses: uint,
        last-collapse-id: uint,
        average-recovery-time: uint,
        most-common-type: uint,
        total-recovery-days: uint,
        longest-stable-period: uint
    }
)

(define-map pattern-analysis
    { user: principal, pattern-type: uint }
    {
        occurrence-count: uint,
        average-stack-size: uint,
        common-trigger: (string-ascii 50),
        last-occurrence: uint
    }
)

(define-map recovery-tracking
    { user: principal, collapse-id: uint }
    {
        recovery-started: uint,
        recovery-completed: bool,
        days-to-recover: uint,
        habits-rebuilt: uint,
        success-rate: uint
    }
)

;; Private Functions

(define-private (calculate-severity (stack-size uint) (avg-difficulty uint) (total-time uint))
    (let
        (
            (size-factor (/ stack-size u10))
            (difficulty-factor avg-difficulty)
            (time-factor (/ total-time u100))
            (severity-score (+ (+ size-factor difficulty-factor) time-factor))
        )
        (if (>= severity-score u20)
            severity-critical
            (if (>= severity-score u15)
                severity-major
                (if (>= severity-score u10)
                    severity-moderate
                    severity-minor
                )
            )
        )
    )
)

(define-private (determine-collapse-type (trigger-habit (string-ascii 50)) (stack-size uint) (avg-difficulty uint))
    (if (> stack-size u30)
        type-overload
        (if (> avg-difficulty u8)
            type-burnout
            (if (> stack-size u20)
                type-time-pressure
                type-complexity
            )
        )
    )
)

(define-private (generate-primary-cause (collapse-type uint))
    (if (is-eq collapse-type type-overload)
        "Stack overload - too many habits added too quickly"
        (if (is-eq collapse-type type-burnout)
            "Burnout - habits too difficult or demanding"
            (if (is-eq collapse-type type-time-pressure)
                "Time pressure - insufficient time allocation"
                "Complexity overload - habits too interdependent"
            )
        )
    )
)

(define-private (calculate-recovery-time (severity uint) (stack-size uint))
    (let
        (
            (base-days (* severity u7))
            (size-penalty (/ stack-size u5))
        )
        (+ base-days size-penalty)
    )
)

(define-private (update-user-history (user principal) (collapse-id uint) (collapse-type uint) (recovery-time uint))
    (let
        (
            (history (default-to
                {
                    total-collapses: u0,
                    last-collapse-id: u0,
                    average-recovery-time: u0,
                    most-common-type: collapse-type,
                    total-recovery-days: u0,
                    longest-stable-period: u0
                }
                (map-get? user-collapse-history user)
            ))
            (new-total-collapses (+ (get total-collapses history) u1))
            (new-total-recovery (+ (get total-recovery-days history) recovery-time))
            (new-avg-recovery (/ new-total-recovery new-total-collapses))
        )
        (map-set user-collapse-history user {
            total-collapses: new-total-collapses,
            last-collapse-id: collapse-id,
            average-recovery-time: new-avg-recovery,
            most-common-type: collapse-type,
            total-recovery-days: new-total-recovery,
            longest-stable-period: (get longest-stable-period history)
        })
    )
)

;; Public Functions

(define-public (record-collapse-event 
    (trigger-habit (string-ascii 50))
    (stack-size uint)
    (total-time-commitment uint)
    (average-difficulty uint)
    (days-since-start uint)
    )
    (let
        (
            (collapse-id (var-get next-collapse-id))
            (severity (calculate-severity stack-size average-difficulty total-time-commitment))
            (collapse-type (determine-collapse-type trigger-habit stack-size average-difficulty))
        )
        ;; Validate inputs
        (asserts! (> stack-size u0) err-invalid-input)
        (asserts! (<= average-difficulty u10) err-invalid-input)
        
        ;; Record collapse event
        (map-set collapse-events collapse-id {
            user: tx-sender,
            timestamp: stacks-block-height,
            trigger-habit: trigger-habit,
            stack-size: stack-size,
            total-time-commitment: total-time-commitment,
            average-difficulty: average-difficulty,
            severity: severity,
            collapse-type: collapse-type,
            days-since-start: days-since-start
        })
        
        (var-set next-collapse-id (+ collapse-id u1))
        (var-set total-collapses (+ (var-get total-collapses) u1))
        
        (ok collapse-id)
    )
)

(define-public (generate-postmortem (collapse-id uint))
    (let
        (
            (collapse (unwrap! (map-get? collapse-events collapse-id) err-not-found))
            (primary-cause (generate-primary-cause (get collapse-type collapse)))
            (recovery-days (calculate-recovery-time (get severity collapse) (get stack-size collapse)))
        )
        (asserts! (is-eq (get user collapse) tx-sender) err-unauthorized)
        
        ;; Generate postmortem memo
        (map-set postmortem-memos collapse-id {
            collapse-id: collapse-id,
            primary-cause: primary-cause,
            contributing-factors: "Multiple factors contributed to stack instability",
            lessons-learned: "Consider gradual habit addition and regular stability checks",
            recovery-recommendations: "Start with 1-3 core habits and rebuild slowly",
            estimated-recovery-days: recovery-days,
            memo-generated-at: stacks-block-height
        })
        
        ;; Update user history
        (update-user-history tx-sender collapse-id (get collapse-type collapse) recovery-days)
        
        ;; Initialize recovery tracking
        (map-set recovery-tracking { user: tx-sender, collapse-id: collapse-id } {
            recovery-started: stacks-block-height,
            recovery-completed: false,
            days-to-recover: u0,
            habits-rebuilt: u0,
            success-rate: u0
        })
        
        (ok collapse-id)
    )
)

(define-public (update-recovery-progress (collapse-id uint) (habits-rebuilt uint) (days-elapsed uint))
    (let
        (
            (recovery (unwrap! (map-get? recovery-tracking { user: tx-sender, collapse-id: collapse-id }) err-not-found))
            (collapse (unwrap! (map-get? collapse-events collapse-id) err-not-found))
        )
        (asserts! (is-eq (get user collapse) tx-sender) err-unauthorized)
        
        (let
            (
                (original-stack-size (get stack-size collapse))
                (recovery-rate (if (> original-stack-size u0)
                    (/ (* habits-rebuilt u100) original-stack-size)
                    u0
                ))
                (is-complete (>= habits-rebuilt original-stack-size))
            )
            (map-set recovery-tracking { user: tx-sender, collapse-id: collapse-id }
                (merge recovery {
                    days-to-recover: days-elapsed,
                    habits-rebuilt: habits-rebuilt,
                    success-rate: recovery-rate,
                    recovery-completed: is-complete
                })
            )
            (ok recovery-rate)
        )
    )
)

(define-public (record-pattern (pattern-type uint) (stack-size uint) (trigger (string-ascii 50)))
    (let
        (
            (existing-pattern (default-to
                {
                    occurrence-count: u0,
                    average-stack-size: u0,
                    common-trigger: "",
                    last-occurrence: u0
                }
                (map-get? pattern-analysis { user: tx-sender, pattern-type: pattern-type })
            ))
            (new-count (+ (get occurrence-count existing-pattern) u1))
            (total-stack-size (+ (* (get average-stack-size existing-pattern) (get occurrence-count existing-pattern)) stack-size))
            (new-avg (/ total-stack-size new-count))
        )
        (map-set pattern-analysis { user: tx-sender, pattern-type: pattern-type } {
            occurrence-count: new-count,
            average-stack-size: new-avg,
            common-trigger: trigger,
            last-occurrence: stacks-block-height
        })
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-collapse-event (collapse-id uint))
    (ok (map-get? collapse-events collapse-id))
)

(define-read-only (get-postmortem (collapse-id uint))
    (ok (map-get? postmortem-memos collapse-id))
)

(define-read-only (get-user-collapse-history (user principal))
    (ok (map-get? user-collapse-history user))
)

(define-read-only (get-pattern-analysis (user principal) (pattern-type uint))
    (ok (map-get? pattern-analysis { user: user, pattern-type: pattern-type }))
)

(define-read-only (get-recovery-status (user principal) (collapse-id uint))
    (ok (map-get? recovery-tracking { user: user, collapse-id: collapse-id }))
)

(define-read-only (get-total-collapses)
    (ok (var-get total-collapses))
)

(define-read-only (predict-collapse-risk (stack-size uint) (avg-difficulty uint) (total-time uint))
    (let
        (
            (severity (calculate-severity stack-size avg-difficulty total-time))
            (risk-score (* severity u25))
        )
        (ok risk-score)
    )
)

