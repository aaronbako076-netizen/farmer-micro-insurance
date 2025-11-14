;; Farmer Micro-Insurance Smart Contract
;; Blockchain-based parametric insurance for agricultural weather risks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-policy (err u102))
(define-constant err-policy-expired (err u103))
(define-constant err-policy-not-active (err u104))
(define-constant err-claim-exists (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invalid-coverage-type (err u107))
(define-constant err-invalid-duration (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-oracle-not-authorized (err u110))
(define-constant err-weather-data-not-found (err u111))
(define-constant err-claim-already-processed (err u112))
(define-constant err-contract-paused (err u113))
(define-constant err-invalid-weather-type (err u114))
(define-constant err-oracle-already-authorized (err u115))

;; Coverage type constants
(define-constant coverage-drought u1)
(define-constant coverage-flood u2)
(define-constant coverage-temperature u3)
(define-constant coverage-comprehensive u4)

;; Weather data type constants
(define-constant weather-rainfall u1)
(define-constant weather-temperature u2)
(define-constant weather-drought-index u3)

;; Claim status constants
(define-constant claim-pending u1)
(define-constant claim-approved u2)
(define-constant claim-rejected u3)
(define-constant claim-paid u4)

;; Policy limits
(define-constant min-coverage-amount u100)
(define-constant max-coverage-amount u10000)
(define-constant min-policy-duration u30)
(define-constant max-policy-duration u365)

;; Data Variables
(define-data-var policy-counter uint u0)
(define-data-var claim-counter uint u0)
(define-data-var weather-data-counter uint u0)
(define-data-var total-policies-issued uint u0)
(define-data-var total-claims-filed uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var total-premiums-collected uint u0)
(define-data-var total-payouts uint u0)
(define-data-var contract-paused bool false)
(define-data-var platform-fee-balance uint u0)
(define-data-var current-block-height uint u0)

;; Data Maps
(define-map policies
  uint
  {
    holder: principal,
    coverage-type: uint,
    coverage-amount: uint,
    premium-paid: uint,
    start-block: uint,
    end-block: uint,
    crop-type: (string-ascii 50),
    location: (string-ascii 100),
    active: bool,
    claimed: bool
  }
)

(define-map claims
  uint
  {
    policy-id: uint,
    claimant: principal,
    claim-amount: uint,
    weather-data-id: uint,
    status: uint,
    filed-block: uint,
    processed-block: uint,
    reason: (string-ascii 200)
  }
)

(define-map weather-data
  uint
  {
    oracle: principal,
    data-type: uint,
    value: int,
    location: (string-ascii 100),
    timestamp: uint,
    block-height: uint,
    verified: bool
  }
)

(define-map oracle-providers
  principal
  {
    authorized: bool,
    reputation-score: uint,
    total-submissions: uint,
    last-submission-block: uint
  }
)

(define-map policy-claims-mapping
  uint
  uint
)

;; Private Functions

(define-private (calculate-base-premium (coverage-amount uint) (duration uint))
  (/ (* coverage-amount duration) u1000)
)

(define-private (apply-coverage-multiplier (base-premium uint) (coverage-type uint))
  (if (is-eq coverage-type coverage-drought)
    (/ (* base-premium u110) u100)
    (if (is-eq coverage-type coverage-flood)
      (/ (* base-premium u120) u100)
      (if (is-eq coverage-type coverage-temperature)
        (/ (* base-premium u115) u100)
        (if (is-eq coverage-type coverage-comprehensive)
          (/ (* base-premium u150) u100)
          base-premium
        )
      )
    )
  )
)

(define-private (validate-coverage-type (coverage-type uint))
  (or
    (is-eq coverage-type coverage-drought)
    (is-eq coverage-type coverage-flood)
    (is-eq coverage-type coverage-temperature)
    (is-eq coverage-type coverage-comprehensive)
  )
)

(define-private (validate-weather-type (weather-type uint))
  (or
    (is-eq weather-type weather-rainfall)
    (is-eq weather-type weather-temperature)
    (is-eq weather-type weather-drought-index)
  )
)

(define-private (is-policy-active-at-height (policy-id uint) (height uint))
  (match (map-get? policies policy-id)
    policy
      (and
        (get active policy)
        (>= height (get start-block policy))
        (<= height (get end-block policy))
        (not (get claimed policy))
      )
    false
  )
)

(define-private (validate-claim-conditions (policy-id uint) (weather-data-id uint) (current-height uint))
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) false))
      (weather (unwrap! (map-get? weather-data weather-data-id) false))
    )
    (and
      (is-policy-active-at-height policy-id current-height)
      (get verified weather)
      (>= (get block-height weather) (get start-block policy))
      (<= (get block-height weather) (get end-block policy))
      (is-eq (get location weather) (get location policy))
    )
  )
)

(define-private (increment-oracle-stats (oracle principal) (current-height uint))
  (match (map-get? oracle-providers oracle)
    provider
      (map-set oracle-providers oracle
        (merge provider
          {
            total-submissions: (+ (get total-submissions provider) u1),
            last-submission-block: current-height
          }
        )
      )
    false
  )
)

;; Read-Only Functions

(define-read-only (get-policy-details (policy-id uint))
  (map-get? policies policy-id)
)

(define-read-only (get-claim-status (claim-id uint))
  (map-get? claims claim-id)
)

(define-read-only (get-weather-data (data-id uint))
  (map-get? weather-data data-id)
)

(define-read-only (is-oracle-authorized (oracle principal))
  (match (map-get? oracle-providers oracle)
    provider (get authorized provider)
    false
  )
)

(define-read-only (get-oracle-stats (oracle principal))
  (map-get? oracle-providers oracle)
)

(define-read-only (check-policy-status (policy-id uint))
  (ok (is-policy-active-at-height policy-id burn-block-height))
)

(define-read-only (calculate-premium (coverage-amount uint) (duration uint) (coverage-type uint))
  (let
    (
      (base (calculate-base-premium coverage-amount duration))
      (adjusted (apply-coverage-multiplier base coverage-type))
      (with-fee (/ (* adjusted u105) u100))
    )
    (ok with-fee)
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-policies: (var-get total-policies-issued),
    total-claims: (var-get total-claims-filed),
    total-paid: (var-get total-claims-paid),
    premiums-collected: (var-get total-premiums-collected),
    total-payouts: (var-get total-payouts),
    paused: (var-get contract-paused)
  })
)

(define-read-only (get-policy-claim (policy-id uint))
  (map-get? policy-claims-mapping policy-id)
)

(define-read-only (get-weather-history (location (string-ascii 100)) (start-block uint) (end-block uint))
  (ok {
    location: location,
    start: start-block,
    end: end-block,
    current-data-count: (var-get weather-data-counter)
  })
)

;; Public Functions

(define-public (purchase-policy
  (coverage-type uint)
  (coverage-amount uint)
  (duration uint)
  (crop-type (string-ascii 50))
  (location (string-ascii 100))
  )
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (base-premium (calculate-base-premium coverage-amount duration))
      (adjusted-premium (apply-coverage-multiplier base-premium coverage-type))
      (final-premium (/ (* adjusted-premium u105) u100))
      (platform-fee (- final-premium adjusted-premium))
      (current-height burn-block-height)
      (end-block (+ current-height duration))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (validate-coverage-type coverage-type) err-invalid-coverage-type)
    (asserts! (and (>= coverage-amount min-coverage-amount) (<= coverage-amount max-coverage-amount)) err-invalid-amount)
    (asserts! (and (>= duration min-policy-duration) (<= duration max-policy-duration)) err-invalid-duration)
    
    (try! (stx-transfer? final-premium tx-sender (as-contract tx-sender)))
    
    (map-set policies policy-id
      {
        holder: tx-sender,
        coverage-type: coverage-type,
        coverage-amount: coverage-amount,
        premium-paid: final-premium,
        start-block: current-height,
        end-block: end-block,
        crop-type: crop-type,
        location: location,
        active: true,
        claimed: false
      }
    )
    
    (var-set policy-counter policy-id)
    (var-set total-policies-issued (+ (var-get total-policies-issued) u1))
    (var-set total-premiums-collected (+ (var-get total-premiums-collected) final-premium))
    (var-set platform-fee-balance (+ (var-get platform-fee-balance) platform-fee))
    
    (ok policy-id)
  )
)

(define-public (file-claim
  (policy-id uint)
  (weather-data-id uint)
  (reason (string-ascii 200))
  )
  (let
    (
      (claim-id (+ (var-get claim-counter) u1))
      (policy (unwrap! (map-get? policies policy-id) err-invalid-policy))
      (weather (unwrap! (map-get? weather-data weather-data-id) err-weather-data-not-found))
      (current-height burn-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get holder policy)) err-not-authorized)
    (asserts! (is-policy-active-at-height policy-id current-height) err-policy-not-active)
    (asserts! (is-none (map-get? policy-claims-mapping policy-id)) err-claim-exists)
    (asserts! (validate-claim-conditions policy-id weather-data-id current-height) err-invalid-policy)
    
    (map-set claims claim-id
      {
        policy-id: policy-id,
        claimant: tx-sender,
        claim-amount: (get coverage-amount policy),
        weather-data-id: weather-data-id,
        status: claim-approved,
        filed-block: current-height,
        processed-block: current-height,
        reason: reason
      }
    )
    
    (map-set policy-claims-mapping policy-id claim-id)
    
    (map-set policies policy-id
      (merge policy { claimed: true, active: false })
    )
    
    (try! (as-contract (stx-transfer? (get coverage-amount policy) tx-sender (get holder policy))))
    
    (var-set claim-counter claim-id)
    (var-set total-claims-filed (+ (var-get total-claims-filed) u1))
    (var-set total-claims-paid (+ (var-get total-claims-paid) u1))
    (var-set total-payouts (+ (var-get total-payouts) (get coverage-amount policy)))
    
    (ok claim-id)
  )
)

(define-public (submit-weather-data
  (data-type uint)
  (value int)
  (location (string-ascii 100))
  )
  (let
    (
      (data-id (+ (var-get weather-data-counter) u1))
      (current-height burn-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-oracle-authorized tx-sender) err-oracle-not-authorized)
    (asserts! (validate-weather-type data-type) err-invalid-weather-type)
    
    (map-set weather-data data-id
      {
        oracle: tx-sender,
        data-type: data-type,
        value: value,
        location: location,
        timestamp: current-height,
        block-height: current-height,
        verified: true
      }
    )
    
    (increment-oracle-stats tx-sender current-height)
    (var-set weather-data-counter data-id)
    
    (ok data-id)
  )
)

(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-oracle-authorized oracle)) err-oracle-already-authorized)
    
    (map-set oracle-providers oracle
      {
        authorized: true,
        reputation-score: u100,
        total-submissions: u0,
        last-submission-block: u0
      }
    )
    (ok true)
  )
)

(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-oracle-authorized oracle) err-oracle-not-authorized)
    
    (match (map-get? oracle-providers oracle)
      provider
        (begin
          (map-set oracle-providers oracle
            (merge provider { authorized: false })
          )
          (ok true)
        )
      err-oracle-not-authorized
    )
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (collect-fees)
  (let
    (
      (fee-amount (var-get platform-fee-balance))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> fee-amount u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? fee-amount tx-sender contract-owner)))
    (var-set platform-fee-balance u0)
    
    (ok fee-amount)
  )
)

(define-public (update-weather-data
  (data-id uint)
  (new-value int)
  )
  (let
    (
      (existing-data (unwrap! (map-get? weather-data data-id) err-weather-data-not-found))
      (current-height burn-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get oracle existing-data)) err-not-authorized)
    (asserts! (is-oracle-authorized tx-sender) err-oracle-not-authorized)
    
    (map-set weather-data data-id
      (merge existing-data { value: new-value, timestamp: current-height })
    )
    
    (ok true)
  )
)

(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-invalid-policy))
    )
    (asserts! (is-eq tx-sender (get holder policy)) err-not-authorized)
    (asserts! (get active policy) err-policy-not-active)
    (asserts! (not (get claimed policy)) err-claim-already-processed)
    
    (map-set policies policy-id
      (merge policy { active: false })
    )
    
    (ok true)
  )
)

;; title: farmer-insurance
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

