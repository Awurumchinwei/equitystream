;; EquityStream - Advanced Token Vesting Smart Contract
;; A production-ready vesting platform for fair token distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-schedule (err u105))
(define-constant err-vesting-not-started (err u106))
(define-constant err-cliff-not-reached (err u107))
(define-constant err-no-tokens-available (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-insufficient-balance (err u110))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-vesting-schedules uint u0)

;; Data Maps
(define-map vesting-schedules
    { beneficiary: principal }
    {
        total-amount: uint,
        released-amount: uint,
        start-block: uint,
        cliff-duration: uint,
        vesting-duration: uint,
        revoked: bool,
        creator: principal
    }
)

(define-map authorized-managers principal bool)

;; Read-only functions

(define-read-only (get-vesting-schedule (beneficiary principal))
    (map-get? vesting-schedules { beneficiary: beneficiary })
)

(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

(define-read-only (is-authorized-manager (manager principal))
    (default-to false (map-get? authorized-managers manager))
)

(define-read-only (get-total-schedules)
    (var-get total-vesting-schedules)
)

(define-read-only (calculate-vested-amount (beneficiary principal))
    (let (
        (schedule (unwrap! (get-vesting-schedule beneficiary) (err err-not-found)))
        (current-block stacks-block-height)
        (start-block (get start-block schedule))
        (cliff-duration (get cliff-duration schedule))
        (vesting-duration (get vesting-duration schedule))
        (total-amount (get total-amount schedule))
        (released-amount (get released-amount schedule))
        (revoked (get revoked schedule))
    )
        (if revoked
            (ok u0)
            (if (< current-block start-block)
                (ok u0)
                (if (< current-block (+ start-block cliff-duration))
                    (ok u0)
                    (if (>= current-block (+ start-block vesting-duration))
                        (ok (- total-amount released-amount))
                        (let (
                            (elapsed-blocks (- current-block start-block))
                            (vested-amount (/ (* total-amount elapsed-blocks) vesting-duration))
                        )
                            (ok (- vested-amount released-amount))
                        )
                    )
                )
            )
        )
    )
)

(define-read-only (get-releasable-amount (beneficiary principal))
    (calculate-vested-amount beneficiary)
)

;; Public functions

(define-public (create-vesting-schedule 
    (beneficiary principal)
    (total-amount uint)
    (start-block uint)
    (cliff-duration uint)
    (vesting-duration uint)
)
    (begin
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-manager tx-sender)) err-unauthorized)
        (asserts! (is-none (get-vesting-schedule beneficiary)) err-already-exists)
        (asserts! (> total-amount u0) err-invalid-amount)
        (asserts! (> vesting-duration u0) err-invalid-schedule)
        (asserts! (<= cliff-duration vesting-duration) err-invalid-schedule)
        (asserts! (>= start-block stacks-block-height) err-invalid-schedule)
        
        (map-set vesting-schedules
            { beneficiary: beneficiary }
            {
                total-amount: total-amount,
                released-amount: u0,
                start-block: start-block,
                cliff-duration: cliff-duration,
                vesting-duration: vesting-duration,
                revoked: false,
                creator: tx-sender
            }
        )
        
        (var-set total-vesting-schedules (+ (var-get total-vesting-schedules) u1))
        (ok true)
    )
)

(define-public (release-tokens (beneficiary principal))
    (let (
        (schedule (unwrap! (get-vesting-schedule beneficiary) err-not-found))
        (releasable (unwrap! (calculate-vested-amount beneficiary) err-no-tokens-available))
    )
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (asserts! (not (get revoked schedule)) err-unauthorized)
        (asserts! (> releasable u0) err-no-tokens-available)
        
        (map-set vesting-schedules
            { beneficiary: beneficiary }
            (merge schedule { released-amount: (+ (get released-amount schedule) releasable) })
        )
        
        ;; In production, this would transfer actual tokens (STX or SIP-010 tokens)
        ;; For now, we just update the state
        (ok releasable)
    )
)

(define-public (revoke-vesting (beneficiary principal))
    (let (
        (schedule (unwrap! (get-vesting-schedule beneficiary) err-not-found))
    )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get creator schedule))) err-unauthorized)
        (asserts! (not (get revoked schedule)) err-unauthorized)
        
        (map-set vesting-schedules
            { beneficiary: beneficiary }
            (merge schedule { revoked: true })
        )
        
        (ok true)
    )
)

(define-public (add-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-authorized-manager manager)) err-already-exists)
        
        (map-set authorized-managers manager true)
        (ok true)
    )
)

(define-public (remove-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-authorized-manager manager) err-not-found)
        
        (map-delete authorized-managers manager)
        (ok true)
    )
)

(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        
        (var-set contract-paused true)
        (ok true)
    )
)

(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (var-get contract-paused) err-contract-paused)
        
        (var-set contract-paused false)
        (ok true)
    )
)

(define-public (update-vesting-schedule
    (beneficiary principal)
    (new-total-amount uint)
)
    (let (
        (schedule (unwrap! (get-vesting-schedule beneficiary) err-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get revoked schedule)) err-unauthorized)
        (asserts! (>= new-total-amount (get released-amount schedule)) err-invalid-amount)
        
        (map-set vesting-schedules
            { beneficiary: beneficiary }
            (merge schedule { total-amount: new-total-amount })
        )
        
        (ok true)
    )
)