;; Toll Payment Contract Smart Contract
;; Handles automated toll payments at checkpoints

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-insufficient-balance (err u203))
(define-constant err-invalid-amount (err u204))
(define-constant err-checkpoint-inactive (err u205))
(define-constant err-invalid-checkpoint (err u206))
(define-constant err-payment-failed (err u207))

;; Data Variables
(define-data-var total-checkpoints uint u0)
(define-data-var total-payments uint u0)
(define-data-var total-revenue uint u0)
(define-data-var base-toll-rate uint u50)

;; Data Maps
(define-map toll-checkpoints
    { checkpoint-id: uint }
    {
        location: (string-ascii 100),
        operator: principal,
        base-rate: uint,
        is-active: bool,
        total-transactions: uint,
        total-collected: uint,
        created-at: uint,
        checkpoint-type: (string-ascii 50)
    }
)

(define-map payment-records
    { payment-id: uint }
    {
        tag-id: (string-ascii 20),
        checkpoint-id: uint,
        amount: uint,
        vehicle-type: (string-ascii 20),
        timestamp: uint,
        payer: principal,
        status: (string-ascii 20)
    }
)

(define-map vehicle-payment-history
    { tag-id: (string-ascii 20), sequence: uint }
    { payment-id: uint }
)

(define-map checkpoint-payment-history
    { checkpoint-id: uint, sequence: uint }
    { payment-id: uint }
)

(define-map vehicle-payment-count
    { tag-id: (string-ascii 20) }
    { count: uint, total-paid: uint }
)

(define-map checkpoint-operators
    { operator: principal }
    {
        is-authorized: bool,
        total-checkpoints: uint,
        total-revenue: uint,
        registration-date: uint
    }
)

(define-map daily-checkpoint-stats
    { checkpoint-id: uint, day: uint }
    {
        transactions: uint,
        revenue: uint,
        unique-vehicles: uint
    }
)

(define-map vehicle-type-rates
    { checkpoint-id: uint, vehicle-type: (string-ascii 20) }
    { rate: uint }
)

;; Read-only functions

(define-read-only (get-checkpoint (checkpoint-id uint))
    (ok (map-get? toll-checkpoints { checkpoint-id: checkpoint-id }))
)

(define-read-only (get-payment-record (payment-id uint))
    (ok (map-get? payment-records { payment-id: payment-id }))
)

(define-read-only (get-vehicle-payment-history (tag-id (string-ascii 20)) (sequence uint))
    (ok (map-get? vehicle-payment-history { tag-id: tag-id, sequence: sequence }))
)

(define-read-only (get-checkpoint-payment-history (checkpoint-id uint) (sequence uint))
    (ok (map-get? checkpoint-payment-history { checkpoint-id: checkpoint-id, sequence: sequence }))
)

(define-read-only (get-vehicle-payment-count (tag-id (string-ascii 20)))
    (ok (default-to
        { count: u0, total-paid: u0 }
        (map-get? vehicle-payment-count { tag-id: tag-id })
    ))
)

(define-read-only (get-checkpoint-operator (operator principal))
    (ok (map-get? checkpoint-operators { operator: operator }))
)

(define-read-only (get-daily-checkpoint-stats (checkpoint-id uint) (day uint))
    (ok (map-get? daily-checkpoint-stats { checkpoint-id: checkpoint-id, day: day }))
)

(define-read-only (get-vehicle-type-rate (checkpoint-id uint) (vehicle-type (string-ascii 20)))
    (ok (default-to
        { rate: u0 }
        (map-get? vehicle-type-rates { checkpoint-id: checkpoint-id, vehicle-type: vehicle-type })
    ))
)

(define-read-only (get-total-checkpoints)
    (ok (var-get total-checkpoints))
)

(define-read-only (get-total-payments)
    (ok (var-get total-payments))
)

(define-read-only (get-total-revenue)
    (ok (var-get total-revenue))
)

(define-read-only (get-base-toll-rate)
    (ok (var-get base-toll-rate))
)

;; Public functions

(define-public (register-checkpoint
    (location (string-ascii 100))
    (base-rate uint)
    (checkpoint-type (string-ascii 50))
)
    (let
        (
            (checkpoint-id (+ (var-get total-checkpoints) u1))
            (operator-data (default-to
                { is-authorized: false, total-checkpoints: u0, total-revenue: u0, registration-date: u0 }
                (map-get? checkpoint-operators { operator: tx-sender })
            ))
        )
        (asserts! (get is-authorized operator-data) err-unauthorized)
        (asserts! (> base-rate u0) err-invalid-amount)
        
        (map-set toll-checkpoints
            { checkpoint-id: checkpoint-id }
            {
                location: location,
                operator: tx-sender,
                base-rate: base-rate,
                is-active: true,
                total-transactions: u0,
                total-collected: u0,
                created-at: stacks-block-height,
                checkpoint-type: checkpoint-type
            }
        )
        
        (map-set checkpoint-operators
            { operator: tx-sender }
            (merge operator-data {
                total-checkpoints: (+ (get total-checkpoints operator-data) u1)
            })
        )
        
        (var-set total-checkpoints checkpoint-id)
        
        (ok checkpoint-id)
    )
)

(define-public (process-toll-payment
    (tag-id (string-ascii 20))
    (checkpoint-id uint)
    (vehicle-type (string-ascii 20))
    (tag-balance uint)
)
    (let
        (
            (checkpoint-data (unwrap! (map-get? toll-checkpoints { checkpoint-id: checkpoint-id }) err-not-found))
            (payment-id (+ (var-get total-payments) u1))
            (toll-amount (calculate-toll checkpoint-id vehicle-type))
            (vehicle-count-data (default-to
                { count: u0, total-paid: u0 }
                (map-get? vehicle-payment-count { tag-id: tag-id })
            ))
            (checkpoint-seq (get total-transactions checkpoint-data))
        )
        (asserts! (get is-active checkpoint-data) err-checkpoint-inactive)
        (asserts! (>= tag-balance toll-amount) err-insufficient-balance)
        
        (map-set payment-records
            { payment-id: payment-id }
            {
                tag-id: tag-id,
                checkpoint-id: checkpoint-id,
                amount: toll-amount,
                vehicle-type: vehicle-type,
                timestamp: stacks-block-height,
                payer: tx-sender,
                status: "completed"
            }
        )
        
        (map-set vehicle-payment-history
            { tag-id: tag-id, sequence: (get count vehicle-count-data) }
            { payment-id: payment-id }
        )
        
        (map-set checkpoint-payment-history
            { checkpoint-id: checkpoint-id, sequence: checkpoint-seq }
            { payment-id: payment-id }
        )
        
        (map-set vehicle-payment-count
            { tag-id: tag-id }
            {
                count: (+ (get count vehicle-count-data) u1),
                total-paid: (+ (get total-paid vehicle-count-data) toll-amount)
            }
        )
        
        (map-set toll-checkpoints
            { checkpoint-id: checkpoint-id }
            (merge checkpoint-data {
                total-transactions: (+ (get total-transactions checkpoint-data) u1),
                total-collected: (+ (get total-collected checkpoint-data) toll-amount)
            })
        )
        
        (var-set total-payments payment-id)
        (var-set total-revenue (+ (var-get total-revenue) toll-amount))
        
        (ok payment-id)
    )
)

(define-public (set-checkpoint-rate (checkpoint-id uint) (new-rate uint))
    (let
        (
            (checkpoint-data (unwrap! (map-get? toll-checkpoints { checkpoint-id: checkpoint-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get operator checkpoint-data)) err-unauthorized)
        (asserts! (> new-rate u0) err-invalid-amount)
        
        (map-set toll-checkpoints
            { checkpoint-id: checkpoint-id }
            (merge checkpoint-data { base-rate: new-rate })
        )
        
        (ok true)
    )
)

(define-public (set-vehicle-type-rate
    (checkpoint-id uint)
    (vehicle-type (string-ascii 20))
    (rate uint)
)
    (let
        (
            (checkpoint-data (unwrap! (map-get? toll-checkpoints { checkpoint-id: checkpoint-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get operator checkpoint-data)) err-unauthorized)
        (asserts! (> rate u0) err-invalid-amount)
        
        (map-set vehicle-type-rates
            { checkpoint-id: checkpoint-id, vehicle-type: vehicle-type }
            { rate: rate }
        )
        
        (ok true)
    )
)

(define-public (activate-checkpoint (checkpoint-id uint))
    (let
        (
            (checkpoint-data (unwrap! (map-get? toll-checkpoints { checkpoint-id: checkpoint-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get operator checkpoint-data)) err-unauthorized)
        
        (map-set toll-checkpoints
            { checkpoint-id: checkpoint-id }
            (merge checkpoint-data { is-active: true })
        )
        
        (ok true)
    )
)

(define-public (deactivate-checkpoint (checkpoint-id uint))
    (let
        (
            (checkpoint-data (unwrap! (map-get? toll-checkpoints { checkpoint-id: checkpoint-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get operator checkpoint-data)) err-unauthorized)
        
        (map-set toll-checkpoints
            { checkpoint-id: checkpoint-id }
            (merge checkpoint-data { is-active: false })
        )
        
        (ok true)
    )
)

(define-public (authorize-checkpoint-operator (operator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set checkpoint-operators
            { operator: operator }
            {
                is-authorized: true,
                total-checkpoints: u0,
                total-revenue: u0,
                registration-date: stacks-block-height
            }
        )
        
        (ok true)
    )
)

(define-public (revoke-checkpoint-operator (operator principal))
    (let
        (
            (operator-data (unwrap! (map-get? checkpoint-operators { operator: operator }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set checkpoint-operators
            { operator: operator }
            (merge operator-data { is-authorized: false })
        )
        
        (ok true)
    )
)

(define-public (update-base-toll-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-rate u0) err-invalid-amount)
        
        (var-set base-toll-rate new-rate)
        
        (ok true)
    )
)

;; Private functions

(define-private (calculate-toll (checkpoint-id uint) (vehicle-type (string-ascii 20)))
    (let
        (
            (checkpoint-data (unwrap-panic (map-get? toll-checkpoints { checkpoint-id: checkpoint-id })))
            (vehicle-rate-data (map-get? vehicle-type-rates { checkpoint-id: checkpoint-id, vehicle-type: vehicle-type }))
        )
        (if (is-some vehicle-rate-data)
            (get rate (unwrap-panic vehicle-rate-data))
            (get base-rate checkpoint-data)
        )
    )
)

