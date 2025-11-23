;; title: FishAudit
;; version: 1.0.0
;; summary: Verifiable on-chain data for seafood freshness and sustainable fishing
;; description: Smart contract that tracks seafood batches with freshness data,
;; sustainable fishing compliance, and oracle-based verification

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-oracle-not-authorized (err u105))
(define-constant err-batch-expired (err u106))

;; Freshness status codes
(define-constant STATUS-FRESH u1)
(define-constant STATUS-ACCEPTABLE u2)
(define-constant STATUS-EXPIRED u3)

;; data vars
;;
(define-data-var next-batch-id uint u1)

;; data maps
;;

;; Map of authorized oracles
(define-map authorized-oracles principal bool)

;; Map of authorized suppliers
(define-map authorized-suppliers principal bool)

;; Main batch data structure
(define-map fish-batches
  { batch-id: uint }
  {
    supplier: principal,
    species: (string-ascii 50),
    catch-date: uint,
    catch-location: (string-ascii 100),
    weight-kg: uint,
    temperature-celsius: int,
    freshness-status: uint,
    sustainable-certified: bool,
    oracle-verified: bool,
    oracle-verifier: (optional principal),
    verification-timestamp: (optional uint),
    metadata-uri: (optional (string-ascii 256))
  }
)

;; Compliance check records
(define-map compliance-checks
  { batch-id: uint, check-id: uint }
  {
    checker: principal,
    check-type: (string-ascii 50),
    passed: bool,
    timestamp: uint,
    notes: (string-ascii 256)
  }
)

;; Track compliance check count per batch
(define-map batch-check-count
  { batch-id: uint }
  { count: uint }
)

;; public functions
;;

;; Initialize contract owner as first oracle and supplier
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles contract-owner true)
    (map-set authorized-suppliers contract-owner true)
    (ok true)
  )
)

;; Register a new fish batch
(define-public (register-batch
    (species (string-ascii 50))
    (catch-date uint)
    (catch-location (string-ascii 100))
    (weight-kg uint)
    (temperature-celsius int)
    (sustainable-certified bool)
    (metadata-uri (optional (string-ascii 256)))
  )
  (let
    (
      (batch-id (var-get next-batch-id))
      (freshness (calculate-freshness-status catch-date temperature-celsius))
    )
    (asserts! (is-authorized-supplier tx-sender) err-not-authorized)
    (asserts! (> weight-kg u0) err-invalid-data)

    (map-set fish-batches
      { batch-id: batch-id }
      {
        supplier: tx-sender,
        species: species,
        catch-date: catch-date,
        catch-location: catch-location,
        weight-kg: weight-kg,
        temperature-celsius: temperature-celsius,
        freshness-status: freshness,
        sustainable-certified: sustainable-certified,
        oracle-verified: false,
        oracle-verifier: none,
        verification-timestamp: none,
        metadata-uri: metadata-uri
      }
    )

    (var-set next-batch-id (+ batch-id u1))
    (ok batch-id)
  )
)

;; Oracle verification of a batch
(define-public (verify-batch
    (batch-id uint)
    (verified bool)
    (new-freshness-status uint)
  )
  (let
    (
      (batch (unwrap! (map-get? fish-batches { batch-id: batch-id }) err-not-found))
    )
    (asserts! (is-authorized-oracle tx-sender) err-oracle-not-authorized)
    (asserts! (or (is-eq new-freshness-status STATUS-FRESH)
                  (is-eq new-freshness-status STATUS-ACCEPTABLE)
                  (is-eq new-freshness-status STATUS-EXPIRED))
              err-invalid-data)

    (map-set fish-batches
      { batch-id: batch-id }
      (merge batch {
        oracle-verified: verified,
        oracle-verifier: (some tx-sender),
        verification-timestamp: (some stacks-block-height),
        freshness-status: new-freshness-status
      })
    )
    (ok true)
  )
)

;; Add compliance check for a batch
(define-public (add-compliance-check
    (batch-id uint)
    (check-type (string-ascii 50))
    (passed bool)
    (notes (string-ascii 256))
  )
  (let
    (
      (batch (unwrap! (map-get? fish-batches { batch-id: batch-id }) err-not-found))
      (current-count (default-to { count: u0 } (map-get? batch-check-count { batch-id: batch-id })))
      (check-id (get count current-count))
    )
    (asserts! (is-authorized-oracle tx-sender) err-oracle-not-authorized)

    (map-set compliance-checks
      { batch-id: batch-id, check-id: check-id }
      {
        checker: tx-sender,
        check-type: check-type,
        passed: passed,
        timestamp: stacks-block-height,
        notes: notes
      }
    )

    (map-set batch-check-count
      { batch-id: batch-id }
      { count: (+ check-id u1) }
    )

    (ok check-id)
  )
)

;; Update batch temperature and freshness
(define-public (update-temperature
    (batch-id uint)
    (new-temperature int)
  )
  (let
    (
      (batch (unwrap! (map-get? fish-batches { batch-id: batch-id }) err-not-found))
      (new-freshness (calculate-freshness-status (get catch-date batch) new-temperature))
    )
    (asserts! (or (is-eq tx-sender (get supplier batch))
                  (is-authorized-oracle tx-sender))
              err-not-authorized)

    (map-set fish-batches
      { batch-id: batch-id }
      (merge batch {
        temperature-celsius: new-temperature,
        freshness-status: new-freshness
      })
    )
    (ok new-freshness)
  )
)

;; Authorize a new oracle
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-oracles oracle true))
  )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-oracles oracle))
  )
)

;; Authorize a new supplier
(define-public (authorize-supplier (supplier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-suppliers supplier true))
  )
)

;; Revoke supplier authorization
(define-public (revoke-supplier (supplier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-suppliers supplier))
  )
)

;; read only functions
;;

;; Get batch information
(define-read-only (get-batch (batch-id uint))
  (ok (map-get? fish-batches { batch-id: batch-id }))
)

;; Get compliance check
(define-read-only (get-compliance-check (batch-id uint) (check-id uint))
  (ok (map-get? compliance-checks { batch-id: batch-id, check-id: check-id }))
)

;; Get total compliance checks for a batch
(define-read-only (get-batch-check-count (batch-id uint))
  (ok (default-to { count: u0 } (map-get? batch-check-count { batch-id: batch-id })))
)

;; Check if principal is authorized oracle
(define-read-only (is-authorized-oracle (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

;; Check if principal is authorized supplier
(define-read-only (is-authorized-supplier (supplier principal))
  (default-to false (map-get? authorized-suppliers supplier))
)

;; Get next batch ID
(define-read-only (get-next-batch-id)
  (ok (var-get next-batch-id))
)

;; Check if batch is verified and fresh
(define-read-only (is-batch-safe (batch-id uint))
  (match (map-get? fish-batches { batch-id: batch-id })
    batch (ok {
      is-safe: (and
        (get oracle-verified batch)
        (or (is-eq (get freshness-status batch) STATUS-FRESH)
            (is-eq (get freshness-status batch) STATUS-ACCEPTABLE))
      ),
      freshness-status: (get freshness-status batch),
      verified: (get oracle-verified batch)
    })
    err-not-found
  )
)

;; private functions
;;

;; Calculate freshness status based on catch date and temperature
(define-private (calculate-freshness-status (catch-date uint) (temperature int))
  (let
    (
      (age-in-blocks (- stacks-block-height catch-date))
      ;; Assuming ~10 minute blocks, 144 blocks = approx 1 day
      (days-old (/ age-in-blocks u144))
    )
    (if (<= temperature 4)
      ;; Cold chain maintained
      (if (<= days-old u3)
        STATUS-FRESH
        (if (<= days-old u7)
          STATUS-ACCEPTABLE
          STATUS-EXPIRED
        )
      )
      ;; Temperature not optimal
      (if (<= days-old u1)
        STATUS-ACCEPTABLE
        STATUS-EXPIRED
      )
    )
  )
)
