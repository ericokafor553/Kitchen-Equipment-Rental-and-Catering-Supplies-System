;; Delivery Coordinator Contract
;; Manages delivery and pickup scheduling, personnel assignments, and logistics

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-DELIVERY-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-DRIVER-NOT-AVAILABLE (err u503))

;; Data Variables
(define-data-var next-delivery-id uint u1)

;; Delivery Types
(define-constant DELIVERY-TYPE-PICKUP u1)
(define-constant DELIVERY-TYPE-RETURN u2)
(define-constant DELIVERY-TYPE-MAINTENANCE u3)

;; Delivery Status
(define-constant STATUS-SCHEDULED u1)
(define-constant STATUS-IN-TRANSIT u2)
(define-constant STATUS-DELIVERED u3)
(define-constant STATUS-FAILED u4)
(define-constant STATUS-CANCELLED u5)

;; Vehicle Types
(define-constant VEHICLE-VAN u1)
(define-constant VEHICLE-TRUCK u2)
(define-constant VEHICLE-CARGO u3)

;; Data Maps
(define-map delivery-records
  { delivery-id: uint }
  {
    reservation-id: uint,
    delivery-type: uint,
    scheduled-date: uint,
    scheduled-time-slot: uint, ;; 1-8 for time slots
    driver: principal,
    vehicle-type: uint,
    pickup-address: (string-ascii 200),
    delivery-address: (string-ascii 200),
    status: uint,
    actual-delivery-time: (optional uint),
    delivery-notes: (string-ascii 300),
    signature-required: bool
  }
)

(define-map driver-schedules
  { driver: principal, date: uint, time-slot: uint }
  { delivery-id: uint }
)

(define-map vehicle-assignments
  { vehicle-id: uint, date: uint }
  { driver: principal, delivery-id: uint }
)

(define-map delivery-confirmations
  { delivery-id: uint }
  {
    confirmed-by: principal,
    confirmation-time: uint,
    recipient-signature: (string-ascii 100),
    condition-notes: (string-ascii 300)
  }
)

;; Read-only functions
(define-read-only (get-delivery-record (delivery-id uint))
  (map-get? delivery-records { delivery-id: delivery-id })
)

(define-read-only (get-next-delivery-id)
  (var-get next-delivery-id)
)

(define-read-only (is-driver-available (driver principal) (date uint) (time-slot uint))
  (is-none (map-get? driver-schedules { driver: driver, date: date, time-slot: time-slot }))
)

(define-read-only (get-delivery-confirmation (delivery-id uint))
  (map-get? delivery-confirmations { delivery-id: delivery-id })
)

;; Public functions
(define-public (schedule-delivery
  (reservation-id uint)
  (delivery-type uint)
  (scheduled-date uint)
  (time-slot uint)
  (driver principal)
  (vehicle-type uint)
  (pickup-address (string-ascii 200))
  (delivery-address (string-ascii 200))
  (signature-required bool)
)
  (let ((delivery-id (var-get next-delivery-id)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= delivery-type u1) (<= delivery-type u3)) ERR-INVALID-INPUT)
    (asserts! (and (>= time-slot u1) (<= time-slot u8)) ERR-INVALID-INPUT)
    (asserts! (and (>= vehicle-type u1) (<= vehicle-type u3)) ERR-INVALID-INPUT)
    (asserts! (> scheduled-date block-height) ERR-INVALID-INPUT)
    (asserts! (is-driver-available driver scheduled-date time-slot) ERR-DRIVER-NOT-AVAILABLE)
    (asserts! (> (len pickup-address) u0) ERR-INVALID-INPUT)
    (asserts! (> (len delivery-address) u0) ERR-INVALID-INPUT)

    ;; Create delivery record
    (map-set delivery-records
      { delivery-id: delivery-id }
      {
        reservation-id: reservation-id,
        delivery-type: delivery-type,
        scheduled-date: scheduled-date,
        scheduled-time-slot: time-slot,
        driver: driver,
        vehicle-type: vehicle-type,
        pickup-address: pickup-address,
        delivery-address: delivery-address,
        status: STATUS-SCHEDULED,
        actual-delivery-time: none,
        delivery-notes: "",
        signature-required: signature-required
      }
    )

    ;; Assign driver to schedule
    (map-set driver-schedules
      { driver: driver, date: scheduled-date, time-slot: time-slot }
      { delivery-id: delivery-id }
    )

    (var-set next-delivery-id (+ delivery-id u1))
    (ok delivery-id)
  )
)

(define-public (start-delivery (delivery-id uint))
  (let ((delivery (unwrap! (get-delivery-record delivery-id) ERR-DELIVERY-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get driver delivery))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status delivery) STATUS-SCHEDULED) ERR-INVALID-INPUT)
    (asserts! (>= block-height (get scheduled-date delivery)) ERR-INVALID-INPUT)

    (map-set delivery-records
      { delivery-id: delivery-id }
      (merge delivery { status: STATUS-IN-TRANSIT })
    )
    (ok true)
  )
)

(define-public (complete-delivery
  (delivery-id uint)
  (delivery-notes (string-ascii 300))
)
  (let ((delivery (unwrap! (get-delivery-record delivery-id) ERR-DELIVERY-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get driver delivery))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status delivery) STATUS-IN-TRANSIT) ERR-INVALID-INPUT)

    (map-set delivery-records
      { delivery-id: delivery-id }
      (merge delivery {
        status: STATUS-DELIVERED,
        actual-delivery-time: (some block-height),
        delivery-notes: delivery-notes
      })
    )
    (ok true)
  )
)

(define-public (confirm-delivery-receipt
  (delivery-id uint)
  (recipient-signature (string-ascii 100))
  (condition-notes (string-ascii 300))
)
  (let ((delivery (unwrap! (get-delivery-record delivery-id) ERR-DELIVERY-NOT-FOUND)))
    (asserts! (is-eq (get status delivery) STATUS-DELIVERED) ERR-INVALID-INPUT)

    (map-set delivery-confirmations
      { delivery-id: delivery-id }
      {
        confirmed-by: tx-sender,
        confirmation-time: block-height,
        recipient-signature: recipient-signature,
        condition-notes: condition-notes
      }
    )
    (ok true)
  )
)

(define-public (cancel-delivery (delivery-id uint))
  (let ((delivery (unwrap! (get-delivery-record delivery-id) ERR-DELIVERY-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status delivery) STATUS-DELIVERED)) ERR-INVALID-INPUT)

    ;; Free up driver schedule
    (map-delete driver-schedules
      {
        driver: (get driver delivery),
        date: (get scheduled-date delivery),
        time-slot: (get scheduled-time-slot delivery)
      }
    )

    (map-set delivery-records
      { delivery-id: delivery-id }
      (merge delivery { status: STATUS-CANCELLED })
    )
    (ok true)
  )
)

(define-public (reschedule-delivery
  (delivery-id uint)
  (new-date uint)
  (new-time-slot uint)
  (new-driver principal)
)
  (let ((delivery (unwrap! (get-delivery-record delivery-id) ERR-DELIVERY-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status delivery) STATUS-SCHEDULED) ERR-INVALID-INPUT)
    (asserts! (is-driver-available new-driver new-date new-time-slot) ERR-DRIVER-NOT-AVAILABLE)

    ;; Free up old schedule
    (map-delete driver-schedules
      {
        driver: (get driver delivery),
        date: (get scheduled-date delivery),
        time-slot: (get scheduled-time-slot delivery)
      }
    )

    ;; Assign new schedule
    (map-set driver-schedules
      { driver: new-driver, date: new-date, time-slot: new-time-slot }
      { delivery-id: delivery-id }
    )

    ;; Update delivery record
    (map-set delivery-records
      { delivery-id: delivery-id }
      (merge delivery {
        scheduled-date: new-date,
        scheduled-time-slot: new-time-slot,
        driver: new-driver
      })
    )
    (ok true)
  )
)
