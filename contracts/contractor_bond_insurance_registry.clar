;; title: contractor_bond_insurance_registry
;; version: 1.0.0
;; summary: Smart contract for Contractor Bond Insurance Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-BOND u400)
(define-constant ERR-EXPIRED u402)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-bonds uint u0)

(define-map contractors
  {contractor-id: uint}
  {name: (string-ascii 100), address: (string-ascii 100), active: bool}
)

(define-map bonds
  {bond-id: uint}
  {contractor-id: uint, amount: uint, issued-at: uint, expires-at: uint, status: (string-ascii 20)}
)

(define-map insurers
  {insurer-id: uint}
  {name: (string-ascii 100), license: (string-ascii 50), active: bool}
)

(define-map bond-policies
  {bond-id: uint}
  {insurer-id: uint, premium: uint, coverage-amount: uint, claim-count: uint}
)

(define-public (register-contractor (contractor-id uint) (name (string-ascii 100)) (address (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? contractors {contractor-id: contractor-id})) (err ERR-ALREADY-EXISTS))
    (map-set contractors {contractor-id: contractor-id} {name: name, address: address, active: true})
    (ok true)
  )
)

(define-public (issue-bond (bond-id uint) (contractor-id uint) (amount uint) (duration uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-some (map-get? contractors {contractor-id: contractor-id})) (err ERR-NOT-FOUND))
    (asserts! (> amount u0) (err ERR-INVALID-BOND))
    (map-set bonds {bond-id: bond-id} {contractor-id: contractor-id, amount: amount, issued-at: burn-block-height, expires-at: (+ burn-block-height duration), status: "active"})
    (var-set total-bonds (+ (var-get total-bonds) u1))
    (ok bond-id)
  )
)

(define-public (attach-policy (bond-id uint) (insurer-id uint) (premium uint) (coverage-amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-some (map-get? bonds {bond-id: bond-id})) (err ERR-NOT-FOUND))
    (asserts! (is-some (map-get? insurers {insurer-id: insurer-id})) (err ERR-NOT-FOUND))
    (map-set bond-policies {bond-id: bond-id} {insurer-id: insurer-id, premium: premium, coverage-amount: coverage-amount, claim-count: u0})
    (ok true)
  )
)

(define-public (file-claim (bond-id uint) (amount uint))
  (begin
    (asserts! (is-some (map-get? bond-policies {bond-id: bond-id})) (err ERR-NOT-FOUND))
    (let ((policy (unwrap! (map-get? bond-policies {bond-id: bond-id}) (err ERR-NOT-FOUND))))
      (asserts! (<= amount (get coverage-amount policy)) (err ERR-INVALID-BOND))
      (map-set bond-policies {bond-id: bond-id} (merge policy {claim-count: (+ (get claim-count policy) u1)}))
      (ok true)
    )
  )
)

(define-public (register-insurer (insurer-id uint) (name (string-ascii 100)) (license (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? insurers {insurer-id: insurer-id})) (err ERR-ALREADY-EXISTS))
    (map-set insurers {insurer-id: insurer-id} {name: name, license: license, active: true})
    (ok true)
  )
)

(define-read-only (get-bond (bond-id uint))
  (map-get? bonds {bond-id: bond-id})
)

(define-read-only (get-contractor (contractor-id uint))
  (map-get? contractors {contractor-id: contractor-id})
)

(define-read-only (get-bond-policy (bond-id uint))
  (map-get? bond-policies {bond-id: bond-id})
)
