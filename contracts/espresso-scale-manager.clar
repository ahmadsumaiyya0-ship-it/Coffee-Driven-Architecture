;; Espresso Scale Manager Contract
;; Scales services horizontally with each double shot
;; Manages resource allocation based on caffeine consumption patterns

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-shot-count (err u101))
(define-constant err-invalid-scale-level (err u102))
(define-constant err-service-not-found (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-shots (err u105))
(define-constant err-max-scale-reached (err u106))

;; Scale levels
(define-constant scale-level-minimal u1)
(define-constant scale-level-low u2)
(define-constant scale-level-medium u3)
(define-constant scale-level-high u4)
(define-constant scale-level-maximum u5)

;; Scaling thresholds (shots required)
(define-constant threshold-low u5)
(define-constant threshold-medium u15)
(define-constant threshold-high u30)
(define-constant threshold-maximum u50)

;; Data Variables
(define-data-var total-espresso-shots uint u0)
(define-data-var global-scale-level uint scale-level-minimal)
(define-data-var total-services uint u0)
(define-data-var auto-scaling-enabled bool true)

;; Data Maps
(define-map services
  { service-id: uint }
  {
    name: (string-ascii 50),
    current-instances: uint,
    max-instances: uint,
    shots-consumed: uint,
    scale-level: uint,
    active: bool,
    owner: principal
  }
)

(define-map service-owners
  { owner: principal }
  { service-count: uint }
)

(define-map shot-history
  { shot-id: uint }
  {
    service-id: uint,
    shots: uint,
    timestamp: uint,
    consumer: principal
  }
)

(define-data-var next-service-id uint u1)
(define-data-var next-shot-id uint u1)

;; Private Functions
(define-private (calculate-scale-level (shots uint))
  (if (>= shots threshold-maximum)
    scale-level-maximum
    (if (>= shots threshold-high)
      scale-level-high
      (if (>= shots threshold-medium)
        scale-level-medium
        (if (>= shots threshold-low)
          scale-level-low
          scale-level-minimal
        )
      )
    )
  )
)

(define-private (calculate-required-instances (scale-level uint))
  (if (is-eq scale-level scale-level-maximum)
    u10
    (if (is-eq scale-level scale-level-high)
      u7
      (if (is-eq scale-level scale-level-medium)
        u5
        (if (is-eq scale-level scale-level-low)
          u3
          u1
        )
      )
    )
  )
)

;; Public Functions

;; Register a new service
(define-public (register-service (name (string-ascii 50)) (max-instances uint))
  (let
    (
      (service-id (var-get next-service-id))
      (owner-data (default-to { service-count: u0 } (map-get? service-owners { owner: tx-sender })))
    )
    (asserts! (> max-instances u0) err-invalid-scale-level)
    (map-set services
      { service-id: service-id }
      {
        name: name,
        current-instances: u1,
        max-instances: max-instances,
        shots-consumed: u0,
        scale-level: scale-level-minimal,
        active: true,
        owner: tx-sender
      }
    )
    (map-set service-owners
      { owner: tx-sender }
      { service-count: (+ (get service-count owner-data) u1) }
    )
    (var-set next-service-id (+ service-id u1))
    (var-set total-services (+ (var-get total-services) u1))
    (ok service-id)
  )
)

;; Add espresso shots for a service
(define-public (add-espresso-shot (service-id uint) (shots uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
      (shot-id (var-get next-shot-id))
      (new-shot-count (+ (get shots-consumed service) shots))
      (new-scale-level (calculate-scale-level new-shot-count))
    )
    (asserts! (get active service) err-service-not-found)
    (asserts! (> shots u0) err-invalid-shot-count)
    (asserts! (<= shots u10) err-invalid-shot-count)
    
    ;; Record shot history
    (map-set shot-history
      { shot-id: shot-id }
      {
        service-id: service-id,
        shots: shots,
        timestamp: stacks-block-height,
        consumer: tx-sender
      }
    )
    
    ;; Update service
    (map-set services
      { service-id: service-id }
      (merge service {
        shots-consumed: new-shot-count,
        scale-level: new-scale-level
      })
    )
    
    ;; Update global counters
    (var-set total-espresso-shots (+ (var-get total-espresso-shots) shots))
    (var-set next-shot-id (+ shot-id u1))
    
    ;; Auto-scale if enabled
    (if (var-get auto-scaling-enabled)
      (begin
        (try! (scale-service service-id))
        (ok { shot-id: shot-id, new-scale-level: new-scale-level })
      )
      (ok { shot-id: shot-id, new-scale-level: new-scale-level })
    )
  )
)

;; Scale a service based on current shot count
(define-public (scale-service (service-id uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
      (required-instances (calculate-required-instances (get scale-level service)))
      (actual-instances (if (<= required-instances (get max-instances service))
                          required-instances
                          (get max-instances service)))
    )
    (asserts! (get active service) err-service-not-found)
    (asserts! (is-eq tx-sender (get owner service)) err-owner-only)
    
    (map-set services
      { service-id: service-id }
      (merge service { current-instances: actual-instances })
    )
    
    (ok actual-instances)
  )
)

;; Reset shot counter for a service (owner only)
(define-public (reset-service-counter (service-id uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
    )
    (asserts! (is-eq tx-sender (get owner service)) err-owner-only)
    
    (map-set services
      { service-id: service-id }
      (merge service {
        shots-consumed: u0,
        scale-level: scale-level-minimal,
        current-instances: u1
      })
    )
    
    (ok true)
  )
)

;; Deactivate a service
(define-public (deactivate-service (service-id uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
    )
    (asserts! (is-eq tx-sender (get owner service)) err-owner-only)
    (asserts! (get active service) err-service-not-found)
    
    (map-set services
      { service-id: service-id }
      (merge service { active: false, current-instances: u0 })
    )
    
    (ok true)
  )
)

;; Toggle auto-scaling (contract owner only)
(define-public (toggle-auto-scaling)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set auto-scaling-enabled (not (var-get auto-scaling-enabled)))
    (ok (var-get auto-scaling-enabled))
  )
)

;; Read-Only Functions

;; Get total espresso shots consumed globally
(define-read-only (get-total-shots)
  (ok (var-get total-espresso-shots))
)

;; Get service details
(define-read-only (get-service-status (service-id uint))
  (ok (map-get? services { service-id: service-id }))
)

;; Get current global scale level
(define-read-only (get-global-scale-level)
  (ok (var-get global-scale-level))
)

;; Calculate required scale level for shot count
(define-read-only (calculate-required-scale (shots uint))
  (ok (calculate-scale-level shots))
)

;; Get service count for an owner
(define-read-only (get-owner-service-count (owner principal))
  (ok (default-to { service-count: u0 } (map-get? service-owners { owner: owner })))
)

;; Get shot history entry
(define-read-only (get-shot-history (shot-id uint))
  (ok (map-get? shot-history { shot-id: shot-id }))
)

;; Get total registered services
(define-read-only (get-total-services)
  (ok (var-get total-services))
)

;; Check if auto-scaling is enabled
(define-read-only (is-auto-scaling-enabled)
  (ok (var-get auto-scaling-enabled))
)

;; Get scaling thresholds
(define-read-only (get-scaling-thresholds)
  (ok {
    low: threshold-low,
    medium: threshold-medium,
    high: threshold-high,
    maximum: threshold-maximum
  })
)

;; title: espresso-scale-manager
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

