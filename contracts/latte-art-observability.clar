;; Latte Art Observability Contract
;; Traces milk foam patterns to infer system health
;; Maps artistic complexity to system health metrics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-pattern (err u201))
(define-constant err-invalid-health-score (err u202))
(define-constant err-system-not-found (err u203))
(define-constant err-alert-not-found (err u204))
(define-constant err-pattern-not-found (err u205))
(define-constant err-unauthorized (err u206))

;; Pattern complexity levels
(define-constant complexity-simple u1)
(define-constant complexity-basic u2)
(define-constant complexity-intermediate u3)
(define-constant complexity-advanced u4)
(define-constant complexity-master u5)

;; Health status levels
(define-constant health-critical u1)
(define-constant health-degraded u2)
(define-constant health-moderate u3)
(define-constant health-good u4)
(define-constant health-excellent u5)

;; Alert severity levels
(define-constant severity-info u1)
(define-constant severity-warning u2)
(define-constant severity-error u3)
(define-constant severity-critical u4)

;; Data Variables
(define-data-var total-patterns uint u0)
(define-data-var total-systems uint u0)
(define-data-var global-health-score uint u100)
(define-data-var active-alerts uint u0)
(define-data-var monitoring-enabled bool true)

;; Data Maps
(define-map systems
  { system-id: uint }
  {
    name: (string-ascii 50),
    health-score: uint,
    pattern-count: uint,
    last-pattern-complexity: uint,
    status: uint,
    active: bool,
    owner: principal,
    created-at: uint
  }
)

(define-map latte-patterns
  { pattern-id: uint }
  {
    system-id: uint,
    complexity: uint,
    foam-quality: uint,
    symmetry: uint,
    detail-level: uint,
    observer: principal,
    timestamp: uint,
    health-impact: int
  }
)

(define-map health-alerts
  { alert-id: uint }
  {
    system-id: uint,
    severity: uint,
    message: (string-ascii 100),
    triggered-by: uint,
    active: bool,
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map system-owners
  { owner: principal }
  { system-count: uint }
)

(define-data-var next-system-id uint u1)
(define-data-var next-pattern-id uint u1)
(define-data-var next-alert-id uint u1)

;; Private Functions

(define-private (calculate-pattern-score (complexity uint) (foam-quality uint) (symmetry uint) (detail-level uint))
  (let
    (
      (base-score (* complexity u10))
      (quality-bonus (* foam-quality u5))
      (symmetry-bonus (* symmetry u3))
      (detail-bonus (* detail-level u2))
    )
    (+ base-score (+ quality-bonus (+ symmetry-bonus detail-bonus)))
  )
)

(define-private (determine-health-status (health-score uint))
  (if (< health-score u20)
    health-critical
    (if (< health-score u40)
      health-degraded
      (if (< health-score u60)
        health-moderate
        (if (< health-score u80)
          health-good
          health-excellent
        )
      )
    )
  )
)

(define-private (calculate-health-impact (complexity uint) (previous-complexity uint))
  (if (> complexity previous-complexity)
    (to-int (- complexity previous-complexity))
    (to-int (- previous-complexity complexity))
  )
)

(define-private (should-trigger-alert (health-score uint) (previous-score uint))
  (or
    (< health-score u30)
    (and (> previous-score u50) (< health-score u40))
  )
)

;; Public Functions

;; Register a new system for monitoring
(define-public (register-system (name (string-ascii 50)))
  (let
    (
      (system-id (var-get next-system-id))
      (owner-data (default-to { system-count: u0 } (map-get? system-owners { owner: tx-sender })))
    )
    (map-set systems
      { system-id: system-id }
      {
        name: name,
        health-score: u100,
        pattern-count: u0,
        last-pattern-complexity: complexity-simple,
        status: health-excellent,
        active: true,
        owner: tx-sender,
        created-at: stacks-block-height
      }
    )
    (map-set system-owners
      { owner: tx-sender }
      { system-count: (+ (get system-count owner-data) u1) }
    )
    (var-set next-system-id (+ system-id u1))
    (var-set total-systems (+ (var-get total-systems) u1))
    (ok system-id)
  )
)

;; Record a new latte art pattern observation
(define-public (record-latte-pattern (system-id uint) (complexity uint) (foam-quality uint) (symmetry uint) (detail-level uint))
  (let
    (
      (system (unwrap! (map-get? systems { system-id: system-id }) err-system-not-found))
      (pattern-id (var-get next-pattern-id))
      (pattern-score (calculate-pattern-score complexity foam-quality symmetry detail-level))
      (health-impact (calculate-health-impact complexity (get last-pattern-complexity system)))
      (new-health-score-calc (if (> health-impact 0)
                          (+ (get health-score system) (to-uint health-impact))
                          (if (< (get health-score system) (to-uint (- 0 health-impact)))
                            u0
                            (- (get health-score system) (to-uint (- 0 health-impact))))))
      (new-health-score (if (> new-health-score-calc u100) u100 new-health-score-calc))
      (new-status (determine-health-status new-health-score))
    )
    (asserts! (get active system) err-system-not-found)
    (asserts! (<= complexity complexity-master) err-invalid-pattern)
    (asserts! (<= foam-quality u10) err-invalid-pattern)
    (asserts! (<= symmetry u10) err-invalid-pattern)
    (asserts! (<= detail-level u10) err-invalid-pattern)
    
    ;; Record pattern
    (map-set latte-patterns
      { pattern-id: pattern-id }
      {
        system-id: system-id,
        complexity: complexity,
        foam-quality: foam-quality,
        symmetry: symmetry,
        detail-level: detail-level,
        observer: tx-sender,
        timestamp: stacks-block-height,
        health-impact: health-impact
      }
    )
    
    ;; Update system
    (map-set systems
      { system-id: system-id }
      (merge system {
        health-score: new-health-score,
        pattern-count: (+ (get pattern-count system) u1),
        last-pattern-complexity: complexity,
        status: new-status
      })
    )
    
    (var-set total-patterns (+ (var-get total-patterns) u1))
    (var-set next-pattern-id (+ pattern-id u1))
    
    ;; Check if alert should be triggered
    (if (should-trigger-alert new-health-score (get health-score system))
      (begin
        (try! (trigger-alert system-id pattern-id))
        (ok { pattern-id: pattern-id, health-score: new-health-score, status: new-status })
      )
      (ok { pattern-id: pattern-id, health-score: new-health-score, status: new-status })
    )
  )
)

;; Update system health status manually
(define-public (update-health-status (system-id uint) (new-health-score uint))
  (let
    (
      (system (unwrap! (map-get? systems { system-id: system-id }) err-system-not-found))
      (new-status (determine-health-status new-health-score))
    )
    (asserts! (is-eq tx-sender (get owner system)) err-unauthorized)
    (asserts! (<= new-health-score u100) err-invalid-health-score)
    
    (map-set systems
      { system-id: system-id }
      (merge system {
        health-score: new-health-score,
        status: new-status
      })
    )
    
    (ok new-status)
  )
)

;; Trigger a health alert
(define-public (trigger-alert (system-id uint) (pattern-id uint))
  (let
    (
      (system (unwrap! (map-get? systems { system-id: system-id }) err-system-not-found))
      (pattern (unwrap! (map-get? latte-patterns { pattern-id: pattern-id }) err-pattern-not-found))
      (alert-id (var-get next-alert-id))
      (severity (if (< (get health-score system) u20)
                   severity-critical
                   (if (< (get health-score system) u40)
                     severity-error
                     severity-warning)))
    )
    (asserts! (get active system) err-system-not-found)
    
    (map-set health-alerts
      { alert-id: alert-id }
      {
        system-id: system-id,
        severity: severity,
        message: "Pattern anomaly detected - health degradation",
        triggered-by: pattern-id,
        active: true,
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    
    (var-set next-alert-id (+ alert-id u1))
    (var-set active-alerts (+ (var-get active-alerts) u1))
    
    (ok alert-id)
  )
)

;; Clear/resolve an active alert
(define-public (clear-alert (alert-id uint))
  (let
    (
      (alert (unwrap! (map-get? health-alerts { alert-id: alert-id }) err-alert-not-found))
      (system (unwrap! (map-get? systems { system-id: (get system-id alert) }) err-system-not-found))
    )
    (asserts! (is-eq tx-sender (get owner system)) err-unauthorized)
    (asserts! (get active alert) err-alert-not-found)
    
    (map-set health-alerts
      { alert-id: alert-id }
      (merge alert {
        active: false,
        resolved-at: (some stacks-block-height)
      })
    )
    
    (var-set active-alerts (- (var-get active-alerts) u1))
    
    (ok true)
  )
)

;; Deactivate a system
(define-public (deactivate-system (system-id uint))
  (let
    (
      (system (unwrap! (map-get? systems { system-id: system-id }) err-system-not-found))
    )
    (asserts! (is-eq tx-sender (get owner system)) err-unauthorized)
    (asserts! (get active system) err-system-not-found)
    
    (map-set systems
      { system-id: system-id }
      (merge system { active: false })
    )
    
    (ok true)
  )
)

;; Toggle monitoring (contract owner only)
(define-public (toggle-monitoring)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set monitoring-enabled (not (var-get monitoring-enabled)))
    (ok (var-get monitoring-enabled))
  )
)

;; Read-Only Functions

;; Get system health score
(define-read-only (get-health-score (system-id uint))
  (ok (get health-score (unwrap! (map-get? systems { system-id: system-id }) err-system-not-found)))
)

;; Get system details
(define-read-only (get-system-status (system-id uint))
  (ok (map-get? systems { system-id: system-id }))
)

;; Get pattern details
(define-read-only (get-pattern-history (pattern-id uint))
  (ok (map-get? latte-patterns { pattern-id: pattern-id }))
)

;; Get alert details
(define-read-only (get-alert-details (alert-id uint))
  (ok (map-get? health-alerts { alert-id: alert-id }))
)

;; Get global health score
(define-read-only (get-global-health-score)
  (ok (var-get global-health-score))
)

;; Get total patterns recorded
(define-read-only (get-total-patterns)
  (ok (var-get total-patterns))
)

;; Get total systems
(define-read-only (get-total-systems)
  (ok (var-get total-systems))
)

;; Get active alerts count
(define-read-only (get-active-alerts-count)
  (ok (var-get active-alerts))
)

;; Get system count for owner
(define-read-only (get-owner-system-count (owner principal))
  (ok (default-to { system-count: u0 } (map-get? system-owners { owner: owner })))
)

;; Check if monitoring is enabled
(define-read-only (is-monitoring-enabled)
  (ok (var-get monitoring-enabled))
)

;; Analyze health trend based on pattern history
(define-read-only (analyze-trend (system-id uint))
  (let
    (
      (system (unwrap! (map-get? systems { system-id: system-id }) err-system-not-found))
      (health-score (get health-score system))
      (status (get status system))
      (pattern-count (get pattern-count system))
    )
    (ok {
      health-score: health-score,
      status: status,
      pattern-count: pattern-count,
      trend: (if (> health-score u70) "improving" "needs-attention")
    })
  )
)

;; title: latte-art-observability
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

