;; Vehicle Tag Registry Smart Contract
;; Registers and links vehicles with unique blockchain tags

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-tag (err u104))
(define-constant err-tag-expired (err u105))
(define-constant err-tag-inactive (err u106))
(define-constant err-invalid-vehicle-type (err u107))

;; Data Variables
(define-data-var total-registered-tags uint u0)
(define-data-var registration-fee uint u100)
(define-data-var renewal-fee uint u50)
(define-data-var tag-validity-period uint u52560) ;; approximately 1 year in blocks

;; Data Maps
(define-map vehicle-tags
    { tag-id: (string-ascii 20) }
    {
        owner: principal,
        vehicle-type: (string-ascii 20),
        vehicle-info: (string-ascii 200),
        registration-date: uint,
        expiry-date: uint,
        status: (string-ascii 20),
        balance: uint,
        total-trips: uint,
        total-spent: uint,
        last-checkpoint: uint
    }
)

(define-map owner-tags
    { owner: principal }
    { tag-count: uint, active-tags: uint }
)

(define-map tag-transfer-history
    { tag-id: (string-ascii 20), sequence: uint }
    {
        from: principal,
        to: principal,
        transfer-date: uint,
        transfer-reason: (string-ascii 100)
    }
)

(define-map vehicle-type-multipliers
    { vehicle-type: (string-ascii 20) }
    { multiplier: uint } ;; base 100, e.g., 100 = 1x, 150 = 1.5x, 200 = 2x
)

(define-map tag-balance-history
    { tag-id: (string-ascii 20), sequence: uint }
    {
        amount: uint,
        transaction-type: (string-ascii 20),
        timestamp: uint,
        description: (string-ascii 100)
    }
)

(define-map authorized-operators
    { operator: principal }
    {
        is-authorized: bool,
        authorization-date: uint,
        operator-name: (string-ascii 100),
        total-operations: uint
    }
)

;; Read-only functions

(define-read-only (get-vehicle-tag (tag-id (string-ascii 20)))
    (ok (map-get? vehicle-tags { tag-id: tag-id }))
)

(define-read-only (get-tag-owner (tag-id (string-ascii 20)))
    (ok (get owner (default-to
        { owner: contract-owner, vehicle-type: "", vehicle-info: "",
          registration-date: u0, expiry-date: u0, status: "",
          balance: u0, total-trips: u0, total-spent: u0, last-checkpoint: u0 }
        (map-get? vehicle-tags { tag-id: tag-id })
    )))
)

(define-read-only (get-tag-balance (tag-id (string-ascii 20)))
    (ok (get balance (default-to
        { owner: contract-owner, vehicle-type: "", vehicle-info: "",
          registration-date: u0, expiry-date: u0, status: "",
          balance: u0, total-trips: u0, total-spent: u0, last-checkpoint: u0 }
        (map-get? vehicle-tags { tag-id: tag-id })
    )))
)

(define-read-only (get-tag-status (tag-id (string-ascii 20)))
    (ok (get status (default-to
        { owner: contract-owner, vehicle-type: "", vehicle-info: "",
          registration-date: u0, expiry-date: u0, status: "",
          balance: u0, total-trips: u0, total-spent: u0, last-checkpoint: u0 }
        (map-get? vehicle-tags { tag-id: tag-id })
    )))
)

(define-read-only (is-tag-active (tag-id (string-ascii 20)))
    (let
        (
            (tag-data (map-get? vehicle-tags { tag-id: tag-id }))
        )
        (if (is-some tag-data)
            (let
                (
                    (tag (unwrap-panic tag-data))
                )
                (ok (and
                    (is-eq (get status tag) "active")
                    (> (get expiry-date tag) stacks-block-height)
                ))
            )
            (ok false)
        )
    )
)

(define-read-only (get-owner-tags (owner principal))
    (ok (default-to
        { tag-count: u0, active-tags: u0 }
        (map-get? owner-tags { owner: owner })
    ))
)

(define-read-only (get-vehicle-type-multiplier (vehicle-type (string-ascii 20)))
    (ok (get multiplier (default-to
        { multiplier: u100 }
        (map-get? vehicle-type-multipliers { vehicle-type: vehicle-type })
    )))
)

(define-read-only (get-tag-transfer-history (tag-id (string-ascii 20)) (sequence uint))
    (ok (map-get? tag-transfer-history { tag-id: tag-id, sequence: sequence }))
)

(define-read-only (get-total-registered-tags)
    (ok (var-get total-registered-tags))
)

(define-read-only (get-registration-fee)
    (ok (var-get registration-fee))
)

(define-read-only (get-authorized-operator (operator principal))
    (ok (map-get? authorized-operators { operator: operator }))
)

;; Public functions

(define-public (register-vehicle-tag
    (tag-id (string-ascii 20))
    (vehicle-type (string-ascii 20))
    (vehicle-info (string-ascii 200))
)
    (let
        (
            (caller tx-sender)
            (expiry (+ stacks-block-height (var-get tag-validity-period)))
        )
        (asserts! (is-none (map-get? vehicle-tags { tag-id: tag-id })) err-already-exists)
        
        (map-set vehicle-tags
            { tag-id: tag-id }
            {
                owner: caller,
                vehicle-type: vehicle-type,
                vehicle-info: vehicle-info,
                registration-date: stacks-block-height,
                expiry-date: expiry,
                status: "active",
                balance: u0,
                total-trips: u0,
                total-spent: u0,
                last-checkpoint: u0
            }
        )
        
        (update-owner-tag-count caller true)
        (var-set total-registered-tags (+ (var-get total-registered-tags) u1))
        
        (ok tag-id)
    )
)

(define-public (add-balance (tag-id (string-ascii 20)) (amount uint))
    (let
        (
            (tag-data (unwrap! (map-get? vehicle-tags { tag-id: tag-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner tag-data)) err-unauthorized)
        (asserts! (> amount u0) err-invalid-tag)
        
        (map-set vehicle-tags
            { tag-id: tag-id }
            (merge tag-data {
                balance: (+ (get balance tag-data) amount)
            })
        )
        
        (ok true)
    )
)

(define-public (deduct-balance (tag-id (string-ascii 20)) (amount uint))
    (let
        (
            (tag-data (unwrap! (map-get? vehicle-tags { tag-id: tag-id }) err-not-found))
            (caller-auth (default-to
                { is-authorized: false, authorization-date: u0, operator-name: "", total-operations: u0 }
                (map-get? authorized-operators { operator: tx-sender })
            ))
        )
        (asserts! (get is-authorized caller-auth) err-unauthorized)
        (asserts! (>= (get balance tag-data) amount) err-invalid-tag)
        
        (map-set vehicle-tags
            { tag-id: tag-id }
            (merge tag-data {
                balance: (- (get balance tag-data) amount),
                total-spent: (+ (get total-spent tag-data) amount),
                total-trips: (+ (get total-trips tag-data) u1),
                last-checkpoint: stacks-block-height
            })
        )
        
        (ok true)
    )
)

(define-public (transfer-tag (tag-id (string-ascii 20)) (new-owner principal) (reason (string-ascii 100)))
    (let
        (
            (tag-data (unwrap! (map-get? vehicle-tags { tag-id: tag-id }) err-not-found))
            (current-owner (get owner tag-data))
            (transfer-count (get-transfer-count tag-id))
        )
        (asserts! (is-eq tx-sender current-owner) err-unauthorized)
        (asserts! (is-eq (get status tag-data) "active") err-tag-inactive)
        
        (map-set tag-transfer-history
            { tag-id: tag-id, sequence: transfer-count }
            {
                from: current-owner,
                to: new-owner,
                transfer-date: stacks-block-height,
                transfer-reason: reason
            }
        )
        
        (map-set vehicle-tags
            { tag-id: tag-id }
            (merge tag-data { owner: new-owner })
        )
        
        (update-owner-tag-count current-owner false)
        (update-owner-tag-count new-owner true)
        
        (ok true)
    )
)

(define-public (renew-tag (tag-id (string-ascii 20)))
    (let
        (
            (tag-data (unwrap! (map-get? vehicle-tags { tag-id: tag-id }) err-not-found))
            (new-expiry (+ stacks-block-height (var-get tag-validity-period)))
        )
        (asserts! (is-eq tx-sender (get owner tag-data)) err-unauthorized)
        
        (map-set vehicle-tags
            { tag-id: tag-id }
            (merge tag-data {
                expiry-date: new-expiry,
                status: "active"
            })
        )
        
        (ok true)
    )
)

(define-public (deactivate-tag (tag-id (string-ascii 20)))
    (let
        (
            (tag-data (unwrap! (map-get? vehicle-tags { tag-id: tag-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner tag-data)) err-unauthorized)
        
        (map-set vehicle-tags
            { tag-id: tag-id }
            (merge tag-data { status: "inactive" })
        )
        
        (ok true)
    )
)

(define-public (reactivate-tag (tag-id (string-ascii 20)))
    (let
        (
            (tag-data (unwrap! (map-get? vehicle-tags { tag-id: tag-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner tag-data)) err-unauthorized)
        (asserts! (> (get expiry-date tag-data) stacks-block-height) err-tag-expired)
        
        (map-set vehicle-tags
            { tag-id: tag-id }
            (merge tag-data { status: "active" })
        )
        
        (ok true)
    )
)

(define-public (set-vehicle-type-multiplier (vehicle-type (string-ascii 20)) (multiplier uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> multiplier u0) err-invalid-vehicle-type)
        
        (map-set vehicle-type-multipliers
            { vehicle-type: vehicle-type }
            { multiplier: multiplier }
        )
        
        (ok true)
    )
)

(define-public (authorize-operator (operator principal) (operator-name (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set authorized-operators
            { operator: operator }
            {
                is-authorized: true,
                authorization-date: stacks-block-height,
                operator-name: operator-name,
                total-operations: u0
            }
        )
        
        (ok true)
    )
)

(define-public (revoke-operator (operator principal))
    (let
        (
            (operator-data (unwrap! (map-get? authorized-operators { operator: operator }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set authorized-operators
            { operator: operator }
            (merge operator-data { is-authorized: false })
        )
        
        (ok true)
    )
)

;; Private functions

(define-private (update-owner-tag-count (owner principal) (is-adding bool))
    (let
        (
            (current-data (default-to
                { tag-count: u0, active-tags: u0 }
                (map-get? owner-tags { owner: owner })
            ))
        )
        (map-set owner-tags
            { owner: owner }
            {
                tag-count: (if is-adding
                    (+ (get tag-count current-data) u1)
                    (- (get tag-count current-data) u1)
                ),
                active-tags: (if is-adding
                    (+ (get active-tags current-data) u1)
                    (- (get active-tags current-data) u1)
                )
            }
        )
    )
)

(define-private (get-transfer-count (tag-id (string-ascii 20)))
    u0
)

