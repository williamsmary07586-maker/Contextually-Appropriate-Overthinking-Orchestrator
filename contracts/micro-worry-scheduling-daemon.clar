;; Micro-Worry-Scheduling-Daemon
;; Queues bite-sized anxieties into productive calendar slots

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-priority (err u105))

;; Status constants
(define-constant status-pending u1)
(define-constant status-scheduled u2)
(define-constant status-in-progress u3)
(define-constant status-resolved u4)

;; Priority constants
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Data Variables
(define-data-var worry-counter uint u0)
(define-data-var total-worries-resolved uint u0)

;; Data Maps
(define-map worries
  { worry-id: uint }
  {
    owner: principal,
    description: (string-ascii 256),
    priority: uint,
    status: uint,
    scheduled-time: (optional uint),
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map user-worry-count
  { user: principal }
  { count: uint }
)

(define-map user-resolved-count
  { user: principal }
  { resolved: uint }
)

;; Private Functions

(define-private (is-valid-status (status uint))
  (or (is-eq status status-pending)
      (is-eq status status-scheduled)
      (is-eq status status-in-progress)
      (is-eq status status-resolved))
)

(define-private (is-valid-priority (priority uint))
  (or (is-eq priority priority-low)
      (is-eq priority priority-medium)
      (is-eq priority priority-high)
      (is-eq priority priority-critical))
)

(define-private (increment-user-worry-count (user principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? user-worry-count { user: user })))
    )
    (map-set user-worry-count
      { user: user }
      { count: (+ (get count current-count) u1) }
    )
  )
)

(define-private (increment-user-resolved-count (user principal))
  (let
    (
      (current-resolved (default-to { resolved: u0 } (map-get? user-resolved-count { user: user })))
    )
    (map-set user-resolved-count
      { user: user }
      { resolved: (+ (get resolved current-resolved) u1) }
    )
  )
)

;; Public Functions

(define-public (register-worry (description (string-ascii 256)) (priority uint))
  (let
    (
      (worry-id (+ (var-get worry-counter) u1))
      (caller tx-sender)
    )
    (asserts! (is-valid-priority priority) err-invalid-priority)
    (map-set worries
      { worry-id: worry-id }
      {
        owner: caller,
        description: description,
        priority: priority,
        status: status-pending,
        scheduled-time: none,
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    (var-set worry-counter worry-id)
    (increment-user-worry-count caller)
    (ok worry-id)
  )
)

(define-public (schedule-worry (worry-id uint) (scheduled-time uint))
  (let
    (
      (worry (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner worry) caller) err-unauthorized)
    (asserts! (is-eq (get status worry) status-pending) err-invalid-status)
    (map-set worries
      { worry-id: worry-id }
      (merge worry {
        status: status-scheduled,
        scheduled-time: (some scheduled-time)
      })
    )
    (ok true)
  )
)

(define-public (update-worry-status (worry-id uint) (new-status uint))
  (let
    (
      (worry (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner worry) caller) err-unauthorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    (map-set worries
      { worry-id: worry-id }
      (merge worry { status: new-status })
    )
    (ok true)
  )
)

(define-public (resolve-worry (worry-id uint))
  (let
    (
      (worry (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner worry) caller) err-unauthorized)
    (map-set worries
      { worry-id: worry-id }
      (merge worry {
        status: status-resolved,
        resolved-at: (some stacks-block-height)
      })
    )
    (var-set total-worries-resolved (+ (var-get total-worries-resolved) u1))
    (increment-user-resolved-count caller)
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-worry-details (worry-id uint))
  (ok (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found))
)

(define-read-only (get-user-worry-count (user principal))
  (ok (get count (default-to { count: u0 } (map-get? user-worry-count { user: user }))))
)

(define-read-only (get-user-resolved-count (user principal))
  (ok (get resolved (default-to { resolved: u0 } (map-get? user-resolved-count { user: user }))))
)

(define-read-only (get-total-worries)
  (ok (var-get worry-counter))
)

(define-read-only (get-total-resolved)
  (ok (var-get total-worries-resolved))
)

(define-read-only (get-worry-owner (worry-id uint))
  (ok (get owner (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found)))
)

(define-read-only (is-worry-resolved (worry-id uint))
  (let
    (
      (worry (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found))
    )
    (ok (is-eq (get status worry) status-resolved))
  )
)

(define-read-only (get-worry-priority (worry-id uint))
  (ok (get priority (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found)))
)

(define-read-only (get-worry-status (worry-id uint))
  (ok (get status (unwrap! (map-get? worries { worry-id: worry-id }) err-not-found)))
)

;; title: micro-worry-scheduling-daemon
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

