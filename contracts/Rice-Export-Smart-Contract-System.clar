(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-CONTRACT (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-NOT-FOUND (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-CUSTOMS-NOT-CLEARED (err u107))
(define-constant ERR-SHIPMENT-NOT-VERIFIED (err u108))

(define-constant CONTRACT-OWNER tx-sender)

(define-data-var next-contract-id uint u1)

(define-map export-contracts
  { contract-id: uint }
  {
    exporter: principal,
    importer: principal,
    rice-quantity: uint,
    price-per-unit: uint,
    total-amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    customs-cleared: bool,
    shipment-verified: bool,
    funds-released: bool,
    penalty-rate: uint
  }
)

(define-map escrow-funds
  { contract-id: uint }
  { amount: uint, deposited: bool }
)

(define-map customs-records
  { contract-id: uint }
  {
    customs-authority: principal,
    clearance-date: uint,
    documentation-hash: (string-ascii 64),
    approved: bool
  }
)

(define-map shipment-records
  { contract-id: uint }
  {
    shipping-company: principal,
    tracking-number: (string-ascii 32),
    departure-date: uint,
    estimated-arrival: uint,
    verified: bool,
    verification-date: uint
  }
)

(define-public (create-export-contract 
  (importer principal)
  (rice-quantity uint)
  (price-per-unit uint))
  (let (
    (contract-id (var-get next-contract-id))
    (total-amount (* rice-quantity price-per-unit))
  )
    (asserts! (> rice-quantity u0) ERR-INVALID-AMOUNT)
    (asserts! (> price-per-unit u0) ERR-INVALID-AMOUNT)
    (asserts! (is-none (map-get? export-contracts { contract-id: contract-id })) ERR-ALREADY-EXISTS)
    
    (map-set export-contracts
      { contract-id: contract-id }
      {
        exporter: tx-sender,
        importer: importer,
        rice-quantity: rice-quantity,
        price-per-unit: price-per-unit,
        total-amount: total-amount,
        status: "created",
        created-at: stacks-block-height,
        customs-cleared: false,
        shipment-verified: false,
        funds-released: false,
        penalty-rate: PENALTY-RATE
      }
    )
    
    (map-set escrow-funds
      { contract-id: contract-id }
      { amount: u0, deposited: false }
    )
    
    (var-set next-contract-id (+ contract-id u1))
    (ok contract-id)
  )
)

(define-public (deposit-funds (contract-id uint))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
    (escrow-data (unwrap! (map-get? escrow-funds { contract-id: contract-id }) ERR-NOT-FOUND))
    (required-amount (get total-amount contract-data))
  )
    (asserts! (is-eq tx-sender (get importer contract-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get deposited escrow-data) false) ERR-INVALID-STATUS)
    (asserts! (>= (stx-get-balance tx-sender) required-amount) ERR-INSUFFICIENT-FUNDS)
    
    (try! (stx-transfer? required-amount tx-sender (as-contract tx-sender)))
    
    (map-set escrow-funds
      { contract-id: contract-id }
      { amount: required-amount, deposited: true }
    )
    
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { status: "funded" })
    )
    
    (ok true)
  )
)

(define-public (submit-customs-clearance
  (contract-id uint)
  (documentation-hash (string-ascii 64)))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
    (escrow-data (unwrap! (map-get? escrow-funds { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get exporter contract-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get deposited escrow-data) true) ERR-INVALID-STATUS)
    (asserts! (is-none (map-get? customs-records { contract-id: contract-id })) ERR-ALREADY-EXISTS)
    
    (map-set customs-records
      { contract-id: contract-id }
      {
        customs-authority: tx-sender,
        clearance-date: stacks-block-height,
        documentation-hash: documentation-hash,
        approved: false
      }
    )
    
    (ok true)
  )
)

(define-public (approve-customs-clearance (contract-id uint))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
    (customs-data (unwrap! (map-get? customs-records { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get customs-authority customs-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get approved customs-data) false) ERR-INVALID-STATUS)
    
    (map-set customs-records
      { contract-id: contract-id }
      (merge customs-data { approved: true })
    )
    
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { customs-cleared: true, status: "customs-cleared" })
    )
    
    (ok true)
  )
)

(define-public (submit-shipment-verification
  (contract-id uint)
  (tracking-number (string-ascii 32))
  (departure-date uint)
  (estimated-arrival uint))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get exporter contract-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get customs-cleared contract-data) true) ERR-CUSTOMS-NOT-CLEARED)
    (asserts! (is-none (map-get? shipment-records { contract-id: contract-id })) ERR-ALREADY-EXISTS)
    
    (map-set shipment-records
      { contract-id: contract-id }
      {
        shipping-company: tx-sender,
        tracking-number: tracking-number,
        departure-date: departure-date,
        estimated-arrival: estimated-arrival,
        verified: false,
        verification-date: u0
      }
    )
    
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { status: "shipped" })
    )
    
    (ok true)
  )
)

(define-public (verify-shipment-receipt (contract-id uint))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
    (shipment-data (unwrap! (map-get? shipment-records { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get importer contract-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get verified shipment-data) false) ERR-INVALID-STATUS)
    
    (map-set shipment-records
      { contract-id: contract-id }
      (merge shipment-data { verified: true, verification-date: stacks-block-height })
    )
    
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { shipment-verified: true, status: "delivered" })
    )
    
    (ok true)
  )
)

(define-public (release-funds (contract-id uint))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
    (escrow-data (unwrap! (map-get? escrow-funds { contract-id: contract-id }) ERR-NOT-FOUND))
    (shipment-data (unwrap! (map-get? shipment-records { contract-id: contract-id }) ERR-NOT-FOUND))
    (penalty (let ((raw-penalty (if (> stacks-block-height (get estimated-arrival shipment-data)) (/ (* (get total-amount contract-data) PENALTY-RATE) u100) u0))) (if (> raw-penalty (get amount escrow-data)) (get amount escrow-data) raw-penalty)))
  )
    (asserts! (is-eq (get customs-cleared contract-data) true) ERR-CUSTOMS-NOT-CLEARED)
    (asserts! (is-eq (get verified shipment-data) true) ERR-SHIPMENT-NOT-VERIFIED)
    (asserts! (is-eq (get funds-released contract-data) false) ERR-INVALID-STATUS)
    (asserts! (is-eq (get deposited escrow-data) true) ERR-INVALID-STATUS)
    (asserts! (or (is-none (map-get? disputes { contract-id: contract-id })) (is-eq (get resolved (unwrap! (map-get? disputes { contract-id: contract-id }) ERR-NOT-FOUND)) true)) ERR-INVALID-STATUS)
    
    (try! (as-contract (stx-transfer? (- (get amount escrow-data) penalty) tx-sender (get exporter contract-data))))
    (if (> penalty u0) (try! (as-contract (stx-transfer? penalty tx-sender (get importer contract-data)))) true)
    
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { funds-released: true, status: "completed" })
    )
    
    (map-set escrow-funds
      { contract-id: contract-id }
      { amount: u0, deposited: false }
    )
    
    (ok true)
  )
)

(define-read-only (get-contract-details (contract-id uint))
  (map-get? export-contracts { contract-id: contract-id })
)

(define-read-only (get-escrow-status (contract-id uint))
  (map-get? escrow-funds { contract-id: contract-id })
)

(define-read-only (get-customs-status (contract-id uint))
  (map-get? customs-records { contract-id: contract-id })
)

(define-read-only (get-shipment-status (contract-id uint))
  (map-get? shipment-records { contract-id: contract-id })
)

(define-read-only (get-next-contract-id)
  (var-get next-contract-id)
)

(define-constant ERR-DISPUTE-NOT-FOUND (err u109))
(define-constant ERR-CONTRACT-NOT-CANCELLABLE (err u110))

(define-map disputes
  { contract-id: uint }
  {
    raiser: principal,
    reason: (string-ascii 100),
    arbitrator: principal,
    resolved: bool,
    resolution: (string-ascii 20),
    raised-at: uint
  }
)

(define-public (raise-dispute
  (contract-id uint)
  (reason (string-ascii 100))
  (arbitrator principal))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get exporter contract-data)) (is-eq tx-sender (get importer contract-data))) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? disputes { contract-id: contract-id })) ERR-ALREADY-EXISTS)
    (asserts! (> (len reason) u0) ERR-INVALID-AMOUNT)
    (map-set disputes
      { contract-id: contract-id }
      {
        raiser: tx-sender,
        reason: reason,
        arbitrator: arbitrator,
        resolved: false,
        resolution: "",
        raised-at: stacks-block-height
      }
    )
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { status: "disputed" })
    )
    (ok true)
  )
)

(define-public (resolve-dispute
  (contract-id uint)
  (resolution (string-ascii 20)))
  (let (
    (dispute-data (unwrap! (map-get? disputes { contract-id: contract-id }) ERR-DISPUTE-NOT-FOUND))
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get arbitrator dispute-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get resolved dispute-data) false) ERR-INVALID-STATUS)
    (asserts! (> (len resolution) u0) ERR-INVALID-AMOUNT)
    (map-set disputes
      { contract-id: contract-id }
      (merge dispute-data { resolved: true, resolution: resolution })
    )
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { status: "dispute-resolved" })
    )
    (ok true)
  )
)

(define-read-only (get-dispute-details (contract-id uint))
  (map-get? disputes { contract-id: contract-id })
)

(define-public (cancel-contract (contract-id uint))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
    (escrow-data (unwrap! (map-get? escrow-funds { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get exporter contract-data)) (is-eq tx-sender (get importer contract-data))) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get funds-released contract-data) true)) ERR-CONTRACT-NOT-CANCELLABLE)
    (asserts! (not (is-eq (get status contract-data) "dispute-resolved")) ERR-CONTRACT-NOT-CANCELLABLE)
    (if (is-eq (get deposited escrow-data) true)
      (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get importer contract-data))))
      true
    )
    (map-set export-contracts
      { contract-id: contract-id }
      (merge contract-data { status: "cancelled" })
    )
    (map-set escrow-funds
      { contract-id: contract-id }
      { amount: u0, deposited: false }
    )
    (ok true)
  )
)

(define-constant ERR-INVALID-RATING (err u111))
(define-constant ERR-LATE-DELIVERY (err u112))
(define-constant PENALTY-RATE u5)

(define-map contract-ratings
  { contract-id: uint, rater: principal }
  { rating: uint, review: (string-ascii 200), rated-at: uint }
)

(define-public (rate-contract
  (contract-id uint)
  (rating uint)
  (review (string-ascii 200)))
  (let (
    (contract-data (unwrap! (map-get? export-contracts { contract-id: contract-id }) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get exporter contract-data)) (is-eq tx-sender (get importer contract-data))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status contract-data) "completed") ERR-INVALID-STATUS)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    (asserts! (is-none (map-get? contract-ratings { contract-id: contract-id, rater: tx-sender })) ERR-ALREADY-EXISTS)
    (map-set contract-ratings
      { contract-id: contract-id, rater: tx-sender }
      { rating: rating, review: review, rated-at: stacks-block-height }
    )
    (ok true)
  )
)

(define-read-only (get-contract-rating (contract-id uint) (rater principal))
  (map-get? contract-ratings { contract-id: contract-id, rater: rater })
)

(define-read-only (get-average-rating (contract-id uint))
  (match (map-get? export-contracts { contract-id: contract-id })
    contract-data
    (let (
      (exporter-rating (default-to u0 (get rating (map-get? contract-ratings { contract-id: contract-id, rater: (get exporter contract-data) }))))
      (importer-rating (default-to u0 (get rating (map-get? contract-ratings { contract-id: contract-id, rater: (get importer contract-data) }))))
      (total-ratings (+ (if (> exporter-rating u0) u1 u0) (if (> importer-rating u0) u1 u0)))
    )
      (if (> total-ratings u0)
        (some (/ (+ exporter-rating importer-rating) total-ratings))
        none
      )
    )
    none
  )
)
