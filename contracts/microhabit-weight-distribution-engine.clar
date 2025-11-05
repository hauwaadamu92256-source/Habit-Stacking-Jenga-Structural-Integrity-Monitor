;; Microhabit Weight Distribution Engine
;; Calculates the wobble introduced by each new habit based on past adherence half-life

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-stack-full (err u104))
(define-constant err-unauthorized (err u105))

;; Maximum values
(define-constant max-stack-height u50)
(define-constant max-difficulty u10)
(define-constant max-time-commitment u480)
(define-constant wobble-threshold u75)

;; Data Variables
(define-data-var next-habit-id uint u1)
(define-data-var global-stability-factor uint u100)

;; Data Maps
(define-map habits
    uint
    {
        owner: principal,
        name: (string-ascii 50),
        difficulty: uint,
        time-commitment: uint,
        adherence-rate: uint,
        start-block: uint,
        stack-position: uint,
        is-active: bool,
        wobble-score: uint
    }
)

(define-map user-stacks
    principal
    {
        total-habits: uint,
        active-habits: uint,
        stability-score: uint,
        total-wobble: uint,
        last-update-block: uint
    }
)

(define-map adherence-history
    { habit-id: uint, period: uint }
    {
        completed-days: uint,
        total-days: uint,
        half-life: uint
    }
)

(define-map stack-metrics
    principal
    {
        max-stability-reached: uint,
        total-collapses: uint,
        average-recovery-time: uint,
        longest-streak: uint
    }
)

;; Private Functions

(define-private (calculate-wobble (difficulty uint) (time-commitment uint) (stack-position uint) (adherence-rate uint))
    (let
        (
            (difficulty-factor (* difficulty u10))
            (time-factor (/ time-commitment u10))
            (position-penalty (* stack-position u5))
            (adherence-discount (/ (* adherence-rate u50) u100))
            (raw-wobble (+ (+ difficulty-factor time-factor) position-penalty))
        )
        (if (> raw-wobble adherence-discount)
            (- raw-wobble adherence-discount)
            u0
        )
    )
)

(define-private (calculate-stability-score (total-wobble uint) (active-habits uint))
    (if (is-eq active-habits u0)
        u100
        (let
            (
                (average-wobble (/ total-wobble active-habits))
                (stability (if (> u100 average-wobble)
                    (- u100 average-wobble)
                    u0
                ))
            )
            stability
        )
    )
)

(define-private (calculate-half-life (completed uint) (total uint))
    (if (is-eq total u0)
        u0
        (let
            (
                (success-rate (/ (* completed u100) total))
            )
            (if (>= success-rate u90)
                u30
                (if (>= success-rate u75)
                    u21
                    (if (>= success-rate u50)
                        u14
                        u7
                    )
                )
            )
        )
    )
)

(define-private (update-stack-stability (user principal) (wobble-delta int))
    (let
        (
            (current-stack (unwrap! (map-get? user-stacks user) false))
            (new-wobble (if (>= wobble-delta 0)
                (+ (get total-wobble current-stack) (to-uint wobble-delta))
                (if (> (get total-wobble current-stack) (to-uint (* wobble-delta -1)))
                    (- (get total-wobble current-stack) (to-uint (* wobble-delta -1)))
                    u0
                )
            ))
            (new-stability (calculate-stability-score new-wobble (get active-habits current-stack)))
        )
        (map-set user-stacks user
            (merge current-stack {
                total-wobble: new-wobble,
                stability-score: new-stability,
                last-update-block: stacks-block-height
            })
        )
        true
    )
)

;; Public Functions

(define-public (initialize-user-stack)
    (let
        (
            (existing-stack (map-get? user-stacks tx-sender))
        )
        (if (is-some existing-stack)
            err-already-exists
            (begin
                (map-set user-stacks tx-sender {
                    total-habits: u0,
                    active-habits: u0,
                    stability-score: u100,
                    total-wobble: u0,
                    last-update-block: stacks-block-height
                })
                (map-set stack-metrics tx-sender {
                    max-stability-reached: u100,
                    total-collapses: u0,
                    average-recovery-time: u0,
                    longest-streak: u0
                })
                (ok true)
            )
        )
    )
)

(define-public (add-habit (name (string-ascii 50)) (difficulty uint) (time-commitment uint))
    (let
        (
            (habit-id (var-get next-habit-id))
            (user-stack (unwrap! (map-get? user-stacks tx-sender) err-not-found))
            (current-position (+ (get active-habits user-stack) u1))
        )
        ;; Validate inputs
        (asserts! (<= difficulty max-difficulty) err-invalid-input)
        (asserts! (<= time-commitment max-time-commitment) err-invalid-input)
        (asserts! (< (get active-habits user-stack) max-stack-height) err-stack-full)
        
        (let
            (
                (initial-adherence u100)
                (wobble (calculate-wobble difficulty time-commitment current-position initial-adherence))
            )
            ;; Create habit
            (map-set habits habit-id {
                owner: tx-sender,
                name: name,
                difficulty: difficulty,
                time-commitment: time-commitment,
                adherence-rate: initial-adherence,
                start-block: stacks-block-height,
                stack-position: current-position,
                is-active: true,
                wobble-score: wobble
            })
            
            ;; Update user stack
            (map-set user-stacks tx-sender
                (merge user-stack {
                    total-habits: (+ (get total-habits user-stack) u1),
                    active-habits: current-position,
                    total-wobble: (+ (get total-wobble user-stack) wobble),
                    stability-score: (calculate-stability-score 
                        (+ (get total-wobble user-stack) wobble) 
                        current-position
                    ),
                    last-update-block: stacks-block-height
                })
            )
            
            ;; Initialize adherence tracking
            (map-set adherence-history { habit-id: habit-id, period: u0 } {
                completed-days: u0,
                total-days: u0,
                half-life: u0
            })
            
            (var-set next-habit-id (+ habit-id u1))
            (ok habit-id)
        )
    )
)

(define-public (update-adherence (habit-id uint) (completed-days uint) (total-days uint))
    (let
        (
            (habit (unwrap! (map-get? habits habit-id) err-not-found))
            (current-period (/ (- stacks-block-height (get start-block habit)) u144))
        )
        (asserts! (is-eq (get owner habit) tx-sender) err-unauthorized)
        (asserts! (get is-active habit) err-invalid-input)
        
        (let
            (
                (half-life (calculate-half-life completed-days total-days))
                (new-adherence (if (is-eq total-days u0)
                    u100
                    (/ (* completed-days u100) total-days)
                ))
                (old-wobble (get wobble-score habit))
                (new-wobble (calculate-wobble 
                    (get difficulty habit)
                    (get time-commitment habit)
                    (get stack-position habit)
                    new-adherence
                ))
                (wobble-change (- (to-int new-wobble) (to-int old-wobble)))
            )
            ;; Update habit
            (map-set habits habit-id
                (merge habit {
                    adherence-rate: new-adherence,
                    wobble-score: new-wobble
                })
            )
            
            ;; Update adherence history
            (map-set adherence-history { habit-id: habit-id, period: current-period } {
                completed-days: completed-days,
                total-days: total-days,
                half-life: half-life
            })
            
            ;; Update stack stability
            (update-stack-stability tx-sender wobble-change)
            
            (ok new-wobble)
        )
    )
)

(define-public (remove-habit (habit-id uint))
    (let
        (
            (habit (unwrap! (map-get? habits habit-id) err-not-found))
            (user-stack (unwrap! (map-get? user-stacks tx-sender) err-not-found))
        )
        (asserts! (is-eq (get owner habit) tx-sender) err-unauthorized)
        (asserts! (get is-active habit) err-invalid-input)
        
        ;; Mark habit as inactive
        (map-set habits habit-id
            (merge habit { is-active: false })
        )
        
        ;; Update user stack
        (map-set user-stacks tx-sender
            (merge user-stack {
                active-habits: (- (get active-habits user-stack) u1),
                total-wobble: (if (> (get total-wobble user-stack) (get wobble-score habit))
                    (- (get total-wobble user-stack) (get wobble-score habit))
                    u0
                ),
                stability-score: (calculate-stability-score
                    (if (> (get total-wobble user-stack) (get wobble-score habit))
                        (- (get total-wobble user-stack) (get wobble-score habit))
                        u0
                    )
                    (- (get active-habits user-stack) u1)
                ),
                last-update-block: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-habit (habit-id uint))
    (ok (map-get? habits habit-id))
)

(define-read-only (get-user-stack (user principal))
    (ok (map-get? user-stacks user))
)

(define-read-only (get-adherence-history (habit-id uint) (period uint))
    (ok (map-get? adherence-history { habit-id: habit-id, period: period }))
)

(define-read-only (get-stack-metrics (user principal))
    (ok (map-get? stack-metrics user))
)

(define-read-only (predict-wobble (difficulty uint) (time-commitment uint) (current-active-habits uint))
    (let
        (
            (predicted-position (+ current-active-habits u1))
            (assumed-adherence u100)
            (wobble (calculate-wobble difficulty time-commitment predicted-position assumed-adherence))
        )
        (ok wobble)
    )
)

(define-read-only (is-stack-stable (user principal))
    (let
        (
            (user-stack (unwrap! (map-get? user-stacks user) (ok false)))
        )
        (ok (>= (get stability-score user-stack) wobble-threshold))
    )
)

