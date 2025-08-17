;; HourX - Project Task Management Smart Contract
;; A decentralized project and task management system

;; Constants
(define-constant project-manager tx-sender)
(define-constant err-manager-only (err u100))
(define-constant err-project-missing (err u101))
(define-constant err-insufficient-capacity (err u102))
(define-constant err-invalid-hours (err u103))
(define-constant err-project-exists (err u104))
(define-constant err-access-denied (err u105))

;; Data Variables
(define-data-var total-projects uint u0)
(define-data-var system-locked bool false)

;; Data Maps
(define-map projects
  { project-id: uint }
  {
    lead: principal,
    project-name: (string-ascii 64),
    total-hours: uint,
    assigned-hours: uint,
    launched-at: uint,
    running: bool
  }
)

(define-map developer-projects
  { developer: principal }
  { project-count: uint, total-hours-assigned: uint }
)

(define-map task-assignments
  { project-id: uint, developer: principal }
  { can-work: bool, hour-limit: uint }
)

;; Read-only functions
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-developer-stats (developer principal))
  (default-to 
    { project-count: u0, total-hours-assigned: u0 }
    (map-get? developer-projects { developer: developer })
  )
)

(define-read-only (get-total-projects)
  (var-get total-projects)
)

(define-read-only (is-system-locked)
  (var-get system-locked)
)

(define-read-only (get-assignment (project-id uint) (developer principal))
  (map-get? task-assignments { project-id: project-id, developer: developer })
)

(define-read-only (is-project-manager (user principal))
  (is-eq user project-manager)
)

;; Private functions
(define-private (update-developer-stats (developer principal) (hours uint))
  (let
    (
      (current-stats (get-developer-stats developer))
      (new-count (+ (get project-count current-stats) u1))
      (new-total (+ (get total-hours-assigned current-stats) hours))
    )
    (map-set developer-projects
      { developer: developer }
      { project-count: new-count, total-hours-assigned: new-total }
    )
  )
)

;; Public functions
(define-public (launch-project (project-name (string-ascii 64)) (total-hours uint))
  (begin
    (asserts! (not (var-get system-locked)) (err u106))
    (asserts! (> total-hours u0) err-invalid-hours)
    (asserts! (<= (len project-name) u64) (err u107))
    
    (let
      (
        (project-id (+ (var-get total-projects) u1))
        (current-block stacks-block-height)
      )
      
      ;; Create new project
      (map-set projects
        { project-id: project-id }
        {
          lead: tx-sender,
          project-name: project-name,
          total-hours: total-hours,
          assigned-hours: u0,
          launched-at: current-block,
          running: true
        }
      )
      
      ;; Update counters
      (var-set total-projects project-id)
      (update-developer-stats tx-sender total-hours)
      
      (ok project-id)
    )
  )
)

(define-public (assign-work (project-id uint) (work-hours uint))
  (begin
    (asserts! (not (var-get system-locked)) (err u106))
    (asserts! (> work-hours u0) err-invalid-hours)
    
    (let
      (
        (project-data (unwrap! (get-project project-id) err-project-missing))
        (current-assigned (get assigned-hours project-data))
        (total-capacity (get total-hours project-data))
        (new-assigned (+ current-assigned work-hours))
      )
      
      ;; Verify project is running
      (asserts! (get running project-data) (err u108))
      
      ;; Verify sufficient capacity
      (asserts! (<= new-assigned total-capacity) err-insufficient-capacity)
      
      ;; Check assignments (lead can always assign)
      (asserts! 
        (or 
          (is-eq tx-sender (get lead project-data))
          (match (get-assignment project-id tx-sender)
            assignment (and 
              (get can-work assignment)
              (<= work-hours (get hour-limit assignment))
            )
            false
          )
        )
        err-access-denied
      )
      
      ;; Update project
      (map-set projects
        { project-id: project-id }
        (merge project-data { assigned-hours: new-assigned })
      )
      
      (ok true)
    )
  )
)

(define-public (authorize-developer (project-id uint) (developer principal) (hour-limit uint))
  (begin
    (let
      (
        (project-data (unwrap! (get-project project-id) err-project-missing))
      )
      
      ;; Only lead can authorize developers
      (asserts! (is-eq tx-sender (get lead project-data)) err-access-denied)
      
      ;; Set assignment
      (map-set task-assignments
        { project-id: project-id, developer: developer }
        { can-work: true, hour-limit: hour-limit }
      )
      
      (ok true)
    )
  )
)

(define-public (remove-developer (project-id uint) (developer principal))
  (begin
    (let
      (
        (project-data (unwrap! (get-project project-id) err-project-missing))
      )
      
      ;; Only lead can remove developers
      (asserts! (is-eq tx-sender (get lead project-data)) err-access-denied)
      
      ;; Remove assignment
      (map-delete task-assignments { project-id: project-id, developer: developer })
      
      (ok true)
    )
  )
)

(define-public (close-project (project-id uint))
  (begin
    (let
      (
        (project-data (unwrap! (get-project project-id) err-project-missing))
      )
      
      ;; Only lead can close
      (asserts! (is-eq tx-sender (get lead project-data)) err-access-denied)
      
      ;; Close project
      (map-set projects
        { project-id: project-id }
        (merge project-data { running: false })
      )
      
      (ok true)
    )
  )
)

(define-public (lock-system)
  (begin
    (asserts! (is-eq tx-sender project-manager) err-manager-only)
    (var-set system-locked true)
    (ok true)
  )
)

(define-public (unlock-system)
  (begin
    (asserts! (is-eq tx-sender project-manager) err-manager-only)
    (var-set system-locked false)
    (ok true)
  )
)

;; Initialize contract
(begin
  (var-set total-projects u0)
  (var-set system-locked false)
)