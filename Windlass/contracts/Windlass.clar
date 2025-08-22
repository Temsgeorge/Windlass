;; Windlass - Port Operations and Cargo Handling Management Smart Contract
;; Complements ShipStream for port-side logistics and cargo operations

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_ALREADY_EXISTS (err u202))
(define-constant ERR_INVALID_AMOUNT (err u203))
(define-constant ERR_INVALID_STATUS (err u204))
(define-constant ERR_INVALID_OPERATION (err u205))
(define-constant ERR_INSUFFICIENT_CAPACITY (err u206))
(define-constant ERR_EQUIPMENT_UNAVAILABLE (err u207))
(define-constant ERR_OPERATION_IN_PROGRESS (err u208))
(define-constant ERR_INVALID_TIMEFRAME (err u209))
(define-constant ERR_INSUFFICIENT_FUNDS (err u210))
(define-constant ERR_BERTH_OCCUPIED (err u211))
(define-constant ERR_INVALID_CARGO_TYPE (err u212))

;; Operation Types
(define-constant OP_LOADING u0)
(define-constant OP_UNLOADING u1)
(define-constant OP_CONTAINER_MOVE u2)
(define-constant OP_INSPECTION u3)
(define-constant OP_MAINTENANCE u4)
(define-constant OP_STORAGE u5)

;; Operation Status
(define-constant STATUS_SCHEDULED u0)
(define-constant STATUS_IN_PROGRESS u1)
(define-constant STATUS_COMPLETED u2)
(define-constant STATUS_CANCELLED u3)
(define-constant STATUS_DELAYED u4)
(define-constant STATUS_FAILED u5)

;; Equipment Types
(define-constant EQUIPMENT_CRANE u0)
(define-constant EQUIPMENT_FORKLIFT u1)
(define-constant EQUIPMENT_REACH_STACKER u2)
(define-constant EQUIPMENT_TERMINAL_TRACTOR u3)
(define-constant EQUIPMENT_CONTAINER_HANDLER u4)

;; Cargo Types
(define-constant CARGO_CONTAINER u0)
(define-constant CARGO_BREAKBULK u1)
(define-constant CARGO_BULK_DRY u2)
(define-constant CARGO_BULK_LIQUID u3)
(define-constant CARGO_VEHICLE u4)
(define-constant CARGO_HAZARDOUS u5)

;; Data Variables
(define-data-var next-operation-id uint u1)
(define-data-var next-berth-id uint u1)
(define-data-var next-equipment-id uint u1)
(define-data-var next-storage-id uint u1)
(define-data-var port-treasury principal CONTRACT_OWNER)
(define-data-var base-operation-fee uint u500000) ;; 0.5 STX in microSTX

;; Port Operations
(define-map port-operations
  { operation-id: uint }
  {
    vessel-id: (string-ascii 50),
    berth-id: uint,
    operation-type: uint,
    cargo-type: uint,
    cargo-quantity: uint,
    cargo-description: (string-ascii 200),
    operator: principal,
    scheduled-start: uint,
    scheduled-end: uint,
    actual-start: (optional uint),
    actual-end: (optional uint),
    status: uint,
    equipment-assigned: (list 5 uint),
    cost: uint,
    special-requirements: (string-ascii 200),
    created-at: uint,
    updated-at: uint
  }
)

;; Berth Management
(define-map berths
  { berth-id: uint }
  {
    berth-name: (string-ascii 30),
    berth-type: (string-ascii 50),
    max-vessel-length: uint,
    max-draft: uint,
    available-equipment: (list 10 uint),
    hourly-rate: uint,
    occupied: bool,
    current-vessel: (optional (string-ascii 50)),
    location-coordinates: (string-ascii 50),
    special-capabilities: (string-ascii 100),
    created-at: uint
  }
)

;; Equipment Management
(define-map equipment
  { equipment-id: uint }
  {
    equipment-name: (string-ascii 50),
    equipment-type: uint,
    capacity: uint,
    hourly-rate: uint,
    available: bool,
    current-operation: (optional uint),
    maintenance-due: uint,
    operator-required: bool,
    location: (string-ascii 50),
    specifications: (string-ascii 200),
    created-at: uint
  }
)

;; Storage Areas
(define-map storage-areas
  { storage-id: uint }
  {
    area-name: (string-ascii 50),
    area-type: (string-ascii 30),
    total-capacity: uint,
    used-capacity: uint,
    cargo-types-allowed: (list 6 uint),
    daily-rate-per-unit: uint,
    climate-controlled: bool,
    security-level: uint,
    location: (string-ascii 50),
    created-at: uint
  }
)

;; Operator Authorizations
(define-map authorized-operators
  { operator: principal }
  {
    operator-name: (string-ascii 50),
    specializations: (list 6 uint),
    certification-level: uint,
    hourly-rate: uint,
    available: bool,
    total-operations: uint,
    success-rate: uint,
    created-at: uint
  }
)

;; Operation Schedules
(define-map operation-schedule
  { date: uint, time-slot: uint }
  {
    berth-id: uint,
    operation-id: (optional uint),
    available: bool
  }
)

;; Equipment Schedules
(define-map equipment-schedule
  { equipment-id: uint, date: uint, time-slot: uint }
  {
    operation-id: (optional uint),
    available: bool,
    maintenance-scheduled: bool
  }
)

;; Cargo Storage Tracking
(define-map cargo-storage
  { cargo-id: uint }
  {
    storage-id: uint,
    cargo-type: uint,
    quantity: uint,
    owner: principal,
    stored-date: uint,
    retrieval-date: (optional uint),
    daily-cost: uint,
    special-handling: (string-ascii 100)
  }
)

;; Revenue Tracking
(define-map daily-revenue
  { date: uint }
  {
    total-operations: uint,
    total-revenue: uint,
    berth-revenue: uint,
    equipment-revenue: uint,
    storage-revenue: uint
  }
)

;; Helper Functions
(define-private (calculate-operation-cost (operation-type uint) (cargo-quantity uint) (duration uint))
  (let
    (
      (base-cost (var-get base-operation-fee))
      (type-multiplier (if (is-eq operation-type OP_LOADING) u1
                          (if (is-eq operation-type OP_UNLOADING) u1
                              (if (is-eq operation-type OP_CONTAINER_MOVE) u2
                                  (if (is-eq operation-type OP_INSPECTION) u3
                                      (if (is-eq operation-type OP_MAINTENANCE) u4
                                          u2))))))
      (quantity-factor (if (> cargo-quantity u100) (/ cargo-quantity u100) u1))
      (duration-factor (if (> duration u8) (/ duration u8) u1))
    )
    (* (* (* base-cost type-multiplier) quantity-factor) duration-factor)
  )
)

(define-private (validate-timeframe (start-time uint) (end-time uint))
  (and 
    (> end-time start-time)
    (> end-time stacks-block-height)
    (<= (- end-time start-time) u168) ;; Max 168 blocks (approximately 1 day)
  )
)

(define-private (check-berth-availability (berth-id uint) (start-time uint) (end-time uint))
  (let
    (
      (berth (map-get? berths { berth-id: berth-id }))
    )
    (match berth
      berth-data (not (get occupied berth-data))
      false
    )
  )
)

(define-private (check-equipment-availability (equipment-ids (list 5 uint)) (start-time uint) (end-time uint))
  (let
    (
      (equipment-list (map check-single-equipment-availability equipment-ids))
    )
    (fold and-equipment-status equipment-list true)
  )
)

(define-private (check-single-equipment-availability (equipment-id uint))
  (let
    (
      (equipment-data (map-get? equipment { equipment-id: equipment-id }))
    )
    (match equipment-data
      equipment-info (get available equipment-info)
      false
    )
  )
)

(define-private (and-equipment-status (available bool) (acc bool))
  (and available acc)
)

;; Port Operations Management
(define-public (schedule-port-operation
  (vessel-id (string-ascii 50))
  (berth-id uint)
  (operation-type uint)
  (cargo-type uint)
  (cargo-quantity uint)
  (cargo-description (string-ascii 200))
  (scheduled-start uint)
  (scheduled-end uint)
  (equipment-needed (list 5 uint))
  (special-requirements (string-ascii 200)))
  (let
    (
      (operation-id (var-get next-operation-id))
      (duration (- scheduled-end scheduled-start))
      (operation-cost (calculate-operation-cost operation-type cargo-quantity duration))
    )
    ;; Validation checks
    (asserts! (<= operation-type OP_STORAGE) ERR_INVALID_OPERATION)
    (asserts! (<= cargo-type CARGO_HAZARDOUS) ERR_INVALID_CARGO_TYPE)
    (asserts! (> cargo-quantity u0) ERR_INVALID_AMOUNT)
    (asserts! (validate-timeframe scheduled-start scheduled-end) ERR_INVALID_TIMEFRAME)
    (asserts! (check-berth-availability berth-id scheduled-start scheduled-end) ERR_BERTH_OCCUPIED)
    (asserts! (check-equipment-availability equipment-needed scheduled-start scheduled-end) ERR_EQUIPMENT_UNAVAILABLE)
    (asserts! (>= (stx-get-balance tx-sender) operation-cost) ERR_INSUFFICIENT_FUNDS)
    
    ;; Transfer operation cost
    (try! (stx-transfer? operation-cost tx-sender (as-contract tx-sender)))
    
    ;; Create operation
    (map-set port-operations
      { operation-id: operation-id }
      {
        vessel-id: vessel-id,
        berth-id: berth-id,
        operation-type: operation-type,
        cargo-type: cargo-type,
        cargo-quantity: cargo-quantity,
        cargo-description: cargo-description,
        operator: tx-sender,
        scheduled-start: scheduled-start,
        scheduled-end: scheduled-end,
        actual-start: none,
        actual-end: none,
        status: STATUS_SCHEDULED,
        equipment-assigned: equipment-needed,
        cost: operation-cost,
        special-requirements: special-requirements,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    
    ;; Reserve berth
    (let
      (
        (berth (unwrap! (map-get? berths { berth-id: berth-id }) ERR_NOT_FOUND))
      )
      (map-set berths
        { berth-id: berth-id }
        (merge berth {
          occupied: true,
          current-vessel: (some vessel-id)
        })
      )
    )
    
    ;; Reserve equipment
    (fold reserve-equipment-fold equipment-needed operation-id)
    
    (var-set next-operation-id (+ operation-id u1))
    (ok operation-id)
  )
)

(define-private (reserve-equipment-fold (equipment-id uint) (operation-id uint))
  (let
    (
      (equipment-data (map-get? equipment { equipment-id: equipment-id }))
    )
    (match equipment-data
      equipment-info
      (begin
        (map-set equipment
          { equipment-id: equipment-id }
          (merge equipment-info {
            available: false,
            current-operation: (some operation-id)
          })
        )
        operation-id
      )
      operation-id
    )
  )
)

(define-public (start-operation (operation-id uint))
  (let
    (
      (operation (unwrap! (map-get? port-operations { operation-id: operation-id }) ERR_NOT_FOUND))
    )
    (asserts! (or
      (is-eq tx-sender (get operator operation))
      (is-eq tx-sender CONTRACT_OWNER)
      (is-some (map-get? authorized-operators { operator: tx-sender }))
    ) ERR_UNAUTHORIZED)
    
    (asserts! (is-eq (get status operation) STATUS_SCHEDULED) ERR_INVALID_STATUS)
    (asserts! (>= stacks-block-height (get scheduled-start operation)) ERR_INVALID_TIMEFRAME)
    
    (map-set port-operations
      { operation-id: operation-id }
      (merge operation {
        status: STATUS_IN_PROGRESS,
        actual-start: (some stacks-block-height),
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (complete-operation (operation-id uint))
  (let
    (
      (operation (unwrap! (map-get? port-operations { operation-id: operation-id }) ERR_NOT_FOUND))
    )
    (asserts! (or
      (is-eq tx-sender (get operator operation))
      (is-eq tx-sender CONTRACT_OWNER)
      (is-some (map-get? authorized-operators { operator: tx-sender }))
    ) ERR_UNAUTHORIZED)
    
    (asserts! (is-eq (get status operation) STATUS_IN_PROGRESS) ERR_INVALID_STATUS)
    
    ;; Update operation status
    (map-set port-operations
      { operation-id: operation-id }
      (merge operation {
        status: STATUS_COMPLETED,
        actual-end: (some stacks-block-height),
        updated-at: stacks-block-height
      })
    )
    
    ;; Release berth
    (let
      (
        (berth (unwrap! (map-get? berths { berth-id: (get berth-id operation) }) ERR_NOT_FOUND))
      )
      (map-set berths
        { berth-id: (get berth-id operation) }
        (merge berth {
          occupied: false,
          current-vessel: none
        })
      )
    )
    
    ;; Release equipment
    (fold release-equipment-fold (get equipment-assigned operation) true)
    
    ;; Update operator stats if applicable
    (match (map-get? authorized-operators { operator: (get operator operation) })
      operator-data
      (map-set authorized-operators
        { operator: (get operator operation) }
        (merge operator-data {
          total-operations: (+ (get total-operations operator-data) u1),
          success-rate: (/ (* (+ (* (get success-rate operator-data) (get total-operations operator-data)) u100) u100) (+ (get total-operations operator-data) u1))
        })
      )
      true
    )
    
    (ok true)
  )
)

(define-private (release-equipment-fold (equipment-id uint) (acc bool))
  (let
    (
      (equipment-data (map-get? equipment { equipment-id: equipment-id }))
    )
    (match equipment-data
      equipment-info
      (begin
        (map-set equipment
          { equipment-id: equipment-id }
          (merge equipment-info {
            available: true,
            current-operation: none
          })
        )
        true
      )
      acc
    )
  )
)

;; Berth Management Functions
(define-public (register-berth
  (berth-name (string-ascii 30))
  (berth-type (string-ascii 50))
  (max-vessel-length uint)
  (max-draft uint)
  (available-equipment (list 10 uint))
  (hourly-rate uint)
  (location-coordinates (string-ascii 50))
  (special-capabilities (string-ascii 100)))
  (let
    (
      (berth-id (var-get next-berth-id))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> (len berth-name) u0) ERR_INVALID_AMOUNT)
    (asserts! (> max-vessel-length u0) ERR_INVALID_AMOUNT)
    (asserts! (> hourly-rate u0) ERR_INVALID_AMOUNT)
    
    (map-set berths
      { berth-id: berth-id }
      {
        berth-name: berth-name,
        berth-type: berth-type,
        max-vessel-length: max-vessel-length,
        max-draft: max-draft,
        available-equipment: available-equipment,
        hourly-rate: hourly-rate,
        occupied: false,
        current-vessel: none,
        location-coordinates: location-coordinates,
        special-capabilities: special-capabilities,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-berth-id (+ berth-id u1))
    (ok berth-id)
  )
)

;; Equipment Management Functions
(define-public (register-equipment
  (equipment-name (string-ascii 50))
  (equipment-type uint)
  (capacity uint)
  (hourly-rate uint)
  (operator-required bool)
  (location (string-ascii 50))
  (specifications (string-ascii 200)))
  (let
    (
      (equipment-id (var-get next-equipment-id))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= equipment-type EQUIPMENT_CONTAINER_HANDLER) ERR_INVALID_OPERATION)
    (asserts! (> capacity u0) ERR_INVALID_AMOUNT)
    (asserts! (> hourly-rate u0) ERR_INVALID_AMOUNT)
    
    (map-set equipment
      { equipment-id: equipment-id }
      {
        equipment-name: equipment-name,
        equipment-type: equipment-type,
        capacity: capacity,
        hourly-rate: hourly-rate,
        available: true,
        current-operation: none,
        maintenance-due: (+ stacks-block-height u8760), ;; Maintenance due in ~60 days
        operator-required: operator-required,
        location: location,
        specifications: specifications,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

;; Operator Authorization Functions
(define-public (authorize-operator
  (operator principal)
  (operator-name (string-ascii 50))
  (specializations (list 6 uint))
  (certification-level uint)
  (hourly-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? authorized-operators { operator: operator })) ERR_ALREADY_EXISTS)
    (asserts! (> certification-level u0) ERR_INVALID_AMOUNT)
    (asserts! (> hourly-rate u0) ERR_INVALID_AMOUNT)
    
    (map-set authorized-operators
      { operator: operator }
      {
        operator-name: operator-name,
        specializations: specializations,
        certification-level: certification-level,
        hourly-rate: hourly-rate,
        available: true,
        total-operations: u0,
        success-rate: u100,
        created-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Storage Management Functions
(define-public (register-storage-area
  (area-name (string-ascii 50))
  (area-type (string-ascii 30))
  (total-capacity uint)
  (cargo-types-allowed (list 6 uint))
  (daily-rate-per-unit uint)
  (climate-controlled bool)
  (security-level uint)
  (location (string-ascii 50)))
  (let
    (
      (storage-id (var-get next-storage-id))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> total-capacity u0) ERR_INVALID_AMOUNT)
    (asserts! (> daily-rate-per-unit u0) ERR_INVALID_AMOUNT)
    (asserts! (<= security-level u5) ERR_INVALID_AMOUNT)
    
    (map-set storage-areas
      { storage-id: storage-id }
      {
        area-name: area-name,
        area-type: area-type,
        total-capacity: total-capacity,
        used-capacity: u0,
        cargo-types-allowed: cargo-types-allowed,
        daily-rate-per-unit: daily-rate-per-unit,
        climate-controlled: climate-controlled,
        security-level: security-level,
        location: location,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-storage-id (+ storage-id u1))
    (ok storage-id)
  )
)

;; Read-only Functions
(define-read-only (get-operation (operation-id uint))
  (map-get? port-operations { operation-id: operation-id })
)

(define-read-only (get-berth (berth-id uint))
  (map-get? berths { berth-id: berth-id })
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-storage-area (storage-id uint))
  (map-get? storage-areas { storage-id: storage-id })
)

(define-read-only (get-authorized-operator (operator principal))
  (map-get? authorized-operators { operator: operator })
)

(define-read-only (check-berth-occupancy (berth-id uint))
  (match (map-get? berths { berth-id: berth-id })
    berth-data (get occupied berth-data)
    false
  )
)

(define-read-only (get-available-berths)
  ;; This would need to be implemented with a more complex iteration in a real scenario
  ;; For now, returns a simple status check
  (ok "Use individual berth checks")
)

(define-read-only (calculate-storage-cost (storage-id uint) (quantity uint) (days uint))
  (match (map-get? storage-areas { storage-id: storage-id })
    storage-data
    (let
      (
        (daily-rate (get daily-rate-per-unit storage-data))
        (total-cost (* (* daily-rate quantity) days))
      )
      (ok total-cost)
    )
    ERR_NOT_FOUND
  )
)

(define-read-only (get-contract-stats)
  {
    next-operation-id: (var-get next-operation-id),
    next-berth-id: (var-get next-berth-id),
    next-equipment-id: (var-get next-equipment-id),
    next-storage-id: (var-get next-storage-id),
    base-operation-fee: (var-get base-operation-fee)
  }
)

;; Admin Functions
(define-public (set-base-operation-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-fee u0) ERR_INVALID_AMOUNT)
    (var-set base-operation-fee new-fee)
    (ok true)
  )
)

(define-public (emergency-cancel-operation (operation-id uint))
  (let
    (
      (operation (unwrap! (map-get? port-operations { operation-id: operation-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    ;; Update operation status
    (map-set port-operations
      { operation-id: operation-id }
      (merge operation {
        status: STATUS_CANCELLED,
        updated-at: stacks-block-height
      })
    )
    
    ;; Release resources if not yet started
    (if (is-eq (get status operation) STATUS_SCHEDULED)
      (begin
        ;; Release berth
        (let
          (
            (berth (unwrap! (map-get? berths { berth-id: (get berth-id operation) }) ERR_NOT_FOUND))
          )
          (map-set berths
            { berth-id: (get berth-id operation) }
            (merge berth {
              occupied: false,
              current-vessel: none
            })
          )
        )
        
        ;; Release equipment
        (fold release-equipment-fold (get equipment-assigned operation) true)
        
        ;; Refund cost
        (try! (as-contract (stx-transfer? (get cost operation) tx-sender (get operator operation))))
        true
      )
      true
    )
    
    (ok true)
  )
)

(define-public (set-equipment-maintenance (equipment-id uint) (maintenance-required bool))
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set equipment
      { equipment-id: equipment-id }
      (merge equipment-data {
        available: (not maintenance-required),
        maintenance-due: (if maintenance-required 
          stacks-block-height 
          (+ stacks-block-height u8760))
      })
    )
    
    (ok true)
  )
)