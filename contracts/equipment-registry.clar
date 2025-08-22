;; Equipment Registry Contract
;; Manages kitchen equipment inventory, specifications, and availability

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u101))
(define-constant ERR-EQUIPMENT-EXISTS (err u102))
(define-constant ERR-INVALID-INPUT (err u103))

;; Data Variables
(define-data-var next-equipment-id uint u1)

;; Equipment Categories
(define-constant CATEGORY-COOKING u1)
(define-constant CATEGORY-BAKING u2)
(define-constant CATEGORY-REFRIGERATION u3)
(define-constant CATEGORY-SERVING u4)
(define-constant CATEGORY-CLEANING u5)

;; Equipment Conditions
(define-constant CONDITION-EXCELLENT u5)
(define-constant CONDITION-GOOD u4)
(define-constant CONDITION-FAIR u3)
(define-constant CONDITION-POOR u2)
(define-constant CONDITION-DAMAGED u1)

;; Equipment Status
(define-constant STATUS-AVAILABLE u1)
(define-constant STATUS-RENTED u2)
(define-constant STATUS-MAINTENANCE u3)
(define-constant STATUS-RETIRED u4)

;; Data Maps
(define-map equipment-registry
  { equipment-id: uint }
  {
    name: (string-ascii 100),
    category: uint,
    description: (string-ascii 500),
    base-price: uint,
    condition: uint,
    status: uint,
    owner: principal,
    created-at: uint,
    last-maintenance: uint
  }
)

(define-map equipment-specifications
  { equipment-id: uint }
  {
    dimensions: (string-ascii 50),
    weight: uint,
    power-requirements: (string-ascii 100),
    capacity: (string-ascii 50),
    special-instructions: (string-ascii 300)
  }
)

;; Read-only functions
(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

(define-read-only (get-equipment-specs (equipment-id uint))
  (map-get? equipment-specifications { equipment-id: equipment-id })
)

(define-read-only (get-next-equipment-id)
  (var-get next-equipment-id)
)

(define-read-only (is-equipment-available (equipment-id uint))
  (match (get-equipment equipment-id)
    equipment (is-eq (get status equipment) STATUS-AVAILABLE)
    false
  )
)

;; Public functions
(define-public (register-equipment
  (name (string-ascii 100))
  (category uint)
  (description (string-ascii 500))
  (base-price uint)
  (dimensions (string-ascii 50))
  (weight uint)
  (power-requirements (string-ascii 100))
  (capacity (string-ascii 50))
  (special-instructions (string-ascii 300))
)
  (let ((equipment-id (var-get next-equipment-id)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= category u1) (<= category u5)) ERR-INVALID-INPUT)
    (asserts! (> base-price u0) ERR-INVALID-INPUT)

    (map-set equipment-registry
      { equipment-id: equipment-id }
      {
        name: name,
        category: category,
        description: description,
        base-price: base-price,
        condition: CONDITION-EXCELLENT,
        status: STATUS-AVAILABLE,
        owner: tx-sender,
        created-at: block-height,
        last-maintenance: block-height
      }
    )

    (map-set equipment-specifications
      { equipment-id: equipment-id }
      {
        dimensions: dimensions,
        weight: weight,
        power-requirements: power-requirements,
        capacity: capacity,
        special-instructions: special-instructions
      }
    )

    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

(define-public (update-equipment-status (equipment-id uint) (new-status uint))
  (let ((equipment (unwrap! (get-equipment equipment-id) ERR-EQUIPMENT-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u4)) ERR-INVALID-INPUT)

    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { status: new-status })
    )
    (ok true)
  )
)

(define-public (update-equipment-condition (equipment-id uint) (new-condition uint))
  (let ((equipment (unwrap! (get-equipment equipment-id) ERR-EQUIPMENT-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-condition u1) (<= new-condition u5)) ERR-INVALID-INPUT)

    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment {
        condition: new-condition,
        last-maintenance: block-height
      })
    )
    (ok true)
  )
)
