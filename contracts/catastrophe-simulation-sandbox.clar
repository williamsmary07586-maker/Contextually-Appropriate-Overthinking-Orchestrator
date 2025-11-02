;; Catastrophe-Simulation-Sandbox
;; Safely runs worst-case scenarios to pre-exhaust your panic

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-impact (err u204))
(define-constant err-simulation-active (err u205))
(define-constant err-simulation-complete (err u206))

;; Impact level constants
(define-constant impact-minimal u1)
(define-constant impact-moderate u2)
(define-constant impact-severe u3)
(define-constant impact-catastrophic u4)

;; Simulation status constants
(define-constant sim-status-created u1)
(define-constant sim-status-running u2)
(define-constant sim-status-completed u3)
(define-constant sim-status-archived u4)

;; Data Variables
(define-data-var scenario-counter uint u0)
(define-data-var total-simulations-run uint u0)
(define-data-var total-panic-exhausted uint u0)
(define-data-var archived-scenarios uint u0)

;; Data Maps
(define-map scenarios
  { scenario-id: uint }
  {
    owner: principal,
    title: (string-ascii 128),
    description: (string-ascii 512),
    impact-level: uint,
    simulation-status: uint,
    panic-level: uint,
    created-at: uint,
    last-simulated: (optional uint),
    simulation-count: uint
  }
)

(define-map simulation-results
  { scenario-id: uint, simulation-run: uint }
  {
    outcome: (string-ascii 256),
    panic-reduction: uint,
    lessons-learned: (string-ascii 256),
    timestamp: uint
  }
)

(define-map user-scenario-count
  { user: principal }
  { count: uint }
)

(define-map user-panic-exhausted
  { user: principal }
  { total-panic: uint }
)

;; Private Functions

(define-private (is-valid-impact (impact uint))
  (or (is-eq impact impact-minimal)
      (is-eq impact impact-moderate)
      (is-eq impact impact-severe)
      (is-eq impact impact-catastrophic))
)

(define-private (is-valid-sim-status (status uint))
  (or (is-eq status sim-status-created)
      (is-eq status sim-status-running)
      (is-eq status sim-status-completed)
      (is-eq status sim-status-archived))
)

(define-private (calculate-panic-reduction (impact-level uint) (panic-level uint))
  (let
    (
      (base-reduction (/ (* panic-level u10) u100))
      (impact-multiplier impact-level)
    )
    (+ base-reduction (* impact-multiplier u5))
  )
)

(define-private (increment-user-scenario-count (user principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? user-scenario-count { user: user })))
    )
    (map-set user-scenario-count
      { user: user }
      { count: (+ (get count current-count) u1) }
    )
  )
)

(define-private (add-user-panic-exhausted (user principal) (panic-amount uint))
  (let
    (
      (current-panic (default-to { total-panic: u0 } (map-get? user-panic-exhausted { user: user })))
    )
    (map-set user-panic-exhausted
      { user: user }
      { total-panic: (+ (get total-panic current-panic) panic-amount) }
    )
  )
)

;; Public Functions

(define-public (create-scenario (title (string-ascii 128)) (description (string-ascii 512)) (impact-level uint))
  (let
    (
      (scenario-id (+ (var-get scenario-counter) u1))
      (caller tx-sender)
    )
    (asserts! (is-valid-impact impact-level) err-invalid-impact)
    (map-set scenarios
      { scenario-id: scenario-id }
      {
        owner: caller,
        title: title,
        description: description,
        impact-level: impact-level,
        simulation-status: sim-status-created,
        panic-level: (* impact-level u25),
        created-at: stacks-block-height,
        last-simulated: none,
        simulation-count: u0
      }
    )
    (var-set scenario-counter scenario-id)
    (increment-user-scenario-count caller)
    (ok scenario-id)
  )
)

(define-public (run-simulation (scenario-id uint) (outcome (string-ascii 256)) (lessons (string-ascii 256)))
  (let
    (
      (scenario (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found))
      (caller tx-sender)
      (sim-count (+ (get simulation-count scenario) u1))
      (panic-reduction (calculate-panic-reduction (get impact-level scenario) (get panic-level scenario)))
    )
    (asserts! (is-eq (get owner scenario) caller) err-unauthorized)
    (asserts! (not (is-eq (get simulation-status scenario) sim-status-archived)) err-simulation-complete)
    
    ;; Update scenario
    (map-set scenarios
      { scenario-id: scenario-id }
      (merge scenario {
        simulation-status: sim-status-running,
        last-simulated: (some stacks-block-height),
        simulation-count: sim-count,
        panic-level: (if (>= (get panic-level scenario) panic-reduction)
                         (- (get panic-level scenario) panic-reduction)
                         u0)
      })
    )
    
    ;; Store simulation result
    (map-set simulation-results
      { scenario-id: scenario-id, simulation-run: sim-count }
      {
        outcome: outcome,
        panic-reduction: panic-reduction,
        lessons-learned: lessons,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update global and user stats
    (var-set total-simulations-run (+ (var-get total-simulations-run) u1))
    (var-set total-panic-exhausted (+ (var-get total-panic-exhausted) panic-reduction))
    (add-user-panic-exhausted caller panic-reduction)
    
    (ok panic-reduction)
  )
)

(define-public (complete-scenario (scenario-id uint))
  (let
    (
      (scenario (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner scenario) caller) err-unauthorized)
    (asserts! (not (is-eq (get simulation-status scenario) sim-status-archived)) err-simulation-complete)
    
    (map-set scenarios
      { scenario-id: scenario-id }
      (merge scenario {
        simulation-status: sim-status-completed
      })
    )
    (ok true)
  )
)

(define-public (archive-scenario (scenario-id uint))
  (let
    (
      (scenario (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner scenario) caller) err-unauthorized)
    (asserts! (is-eq (get simulation-status scenario) sim-status-completed) err-simulation-active)
    
    (map-set scenarios
      { scenario-id: scenario-id }
      (merge scenario {
        simulation-status: sim-status-archived
      })
    )
    (var-set archived-scenarios (+ (var-get archived-scenarios) u1))
    (ok true)
  )
)

(define-public (update-panic-level (scenario-id uint) (new-panic-level uint))
  (let
    (
      (scenario (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner scenario) caller) err-unauthorized)
    (map-set scenarios
      { scenario-id: scenario-id }
      (merge scenario { panic-level: new-panic-level })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-scenario-details (scenario-id uint))
  (ok (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found))
)

(define-read-only (get-simulation-result (scenario-id uint) (simulation-run uint))
  (ok (unwrap! (map-get? simulation-results { scenario-id: scenario-id, simulation-run: simulation-run }) err-not-found))
)

(define-read-only (get-user-scenario-count (user principal))
  (ok (get count (default-to { count: u0 } (map-get? user-scenario-count { user: user }))))
)

(define-read-only (get-user-panic-exhausted (user principal))
  (ok (get total-panic (default-to { total-panic: u0 } (map-get? user-panic-exhausted { user: user }))))
)

(define-read-only (get-total-scenarios)
  (ok (var-get scenario-counter))
)

(define-read-only (get-total-simulations)
  (ok (var-get total-simulations-run))
)

(define-read-only (get-total-panic-exhausted)
  (ok (var-get total-panic-exhausted))
)

(define-read-only (get-archived-count)
  (ok (var-get archived-scenarios))
)

(define-read-only (get-scenario-owner (scenario-id uint))
  (ok (get owner (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found)))
)

(define-read-only (get-scenario-panic-level (scenario-id uint))
  (ok (get panic-level (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found)))
)

(define-read-only (is-scenario-archived (scenario-id uint))
  (let
    (
      (scenario (unwrap! (map-get? scenarios { scenario-id: scenario-id }) err-not-found))
    )
    (ok (is-eq (get simulation-status scenario) sim-status-archived))
  )
)

;; title: catastrophe-simulation-sandbox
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

