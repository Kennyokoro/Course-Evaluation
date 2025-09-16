;; ACADEMIC COURSE EVALUATION SYSTEM SMART CONTRACT
;;
;; A decentralized blockchain platform for transparent and tamper-proof academic 
;; course evaluations. This system enables educational institutions to manage 
;; course offerings, track student enrollments, collect anonymous feedback, and 
;; generate performance analytics while ensuring data integrity and preventing 
;; fraudulent submissions.

;; System owner with full administrative privileges
(define-constant system-administrator tx-sender)

;; Rating system boundaries
(define-constant min-allowed-rating u1)
(define-constant max-allowed-rating u5)

;; Content length constraints
(define-constant max-course-name-length u100)
(define-constant max-feedback-text-length u500)

;; Error code definitions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-COURSE-DOES-NOT-EXIST (err u101))
(define-constant ERR-COURSE-ALREADY-REGISTERED (err u102))
(define-constant ERR-INSUFFICIENT-PRIVILEGES (err u103))
(define-constant ERR-RATING-OUT-OF-BOUNDS (err u104))
(define-constant ERR-DUPLICATE-EVALUATION-SUBMISSION (err u105))
(define-constant ERR-STUDENT-NOT-REGISTERED (err u106))
(define-constant ERR-EVALUATION-PERIOD-CLOSED (err u107))
(define-constant ERR-INVALID-INPUT-FORMAT (err u108))
(define-constant ERR-INVALID-COURSE-ID (err u109))

;; Course information registry
(define-map course-registry
  { course-id: uint }
  {
    title: (string-ascii 100),
    instructor-address: principal,
    evaluation-active: bool
  }
)

;; Student evaluation submissions
(define-map evaluation-submissions
  { course-id: uint, student-address: principal }
  {
    rating-score: uint,
    feedback-text: (string-utf8 500),
    submitted-at-block: uint
  }
)

;; Student enrollment records
(define-map enrollment-registry
  { course-id: uint, student-address: principal }
  { is-enrolled: bool }
)

;; Course statistics aggregation
(define-map course-analytics
  { course-id: uint }
  {
    total-rating-points: uint,
    evaluation-count: uint
  }
)

;; Global course identifier counter
(define-data-var next-course-id uint u0)

;; Check if caller has system administrator rights
(define-read-only (is-system-admin)
  (is-eq tx-sender system-administrator)
)

;; Verify if caller is the assigned instructor for a course
(define-read-only (is-course-instructor (course-id uint))
  (match (get-course-details course-id)
    course-info (is-eq tx-sender (get instructor-address course-info))
    false
  )
)

;; Check if caller has management permissions for a course
(define-read-only (can-manage-course (course-id uint))
  (or 
    (is-system-admin)
    (is-course-instructor course-id)
  )
)

;; Validate course name meets requirements
(define-read-only (is-valid-course-name (course-name (string-ascii 100)))
  (and 
    (> (len course-name) u0)
    (<= (len course-name) max-course-name-length)
  )
)

;; Validate feedback text meets requirements
(define-read-only (is-valid-feedback (feedback-text (string-utf8 500)))
  (and 
    (> (len feedback-text) u0)
    (<= (len feedback-text) max-feedback-text-length)
  )
)

;; Validate rating is within acceptable range
(define-read-only (is-valid-rating (rating uint))
  (and 
    (>= rating min-allowed-rating)
    (<= rating max-allowed-rating)
  )
)

;; Validate course ID exists in system
(define-read-only (is-valid-course-id (course-id uint))
  (and 
    (> course-id u0)
    (<= course-id (var-get next-course-id))
  )
)

;; Retrieve course information by ID
(define-read-only (get-course-details (course-id uint))
  (map-get? course-registry { course-id: course-id })
)

;; Check if student is enrolled in specific course
(define-read-only (is-student-enrolled (course-id uint) (student-address principal))
  (default-to 
    false
    (get is-enrolled 
         (map-get? enrollment-registry 
                   { course-id: course-id, student-address: student-address }))
  )
)

;; Get student's evaluation for a course
(define-read-only (get-student-evaluation (course-id uint) (student-address principal))
  (map-get? evaluation-submissions 
    { course-id: course-id, student-address: student-address })
)

;; Calculate average rating for a course
(define-read-only (get-course-average-rating (course-id uint))
  (match (map-get? course-analytics { course-id: course-id })
    analytics-data 
      (let (
        (total-points (get total-rating-points analytics-data))
        (total-evaluations (get evaluation-count analytics-data))
      )
        (if (> total-evaluations u0)
          (/ total-points total-evaluations)
          u0
        )
      )
    u0
  )
)

;; Get total number of evaluations for a course
(define-read-only (get-evaluation-count (course-id uint))
  (default-to
    u0
    (get evaluation-count 
         (map-get? course-analytics { course-id: course-id }))
  )
)

;; Get current course counter value
(define-read-only (get-total-courses)
  (var-get next-course-id)
)

;; Create a new course in the system
(define-public (create-new-course (course-title (string-ascii 100)))
  (let ((new-course-id (+ (var-get next-course-id) u1)))
    
    ;; Only system administrators can create courses
    (asserts! (is-system-admin) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate course title format
    (asserts! (is-valid-course-name course-title) ERR-INVALID-INPUT-FORMAT)
    
    ;; Register new course
    (map-set course-registry
      { course-id: new-course-id }
      {
        title: course-title,
        instructor-address: tx-sender,
        evaluation-active: true
      }
    )
    
    ;; Initialize analytics tracking
    (map-set course-analytics
      { course-id: new-course-id }
      {
        total-rating-points: u0,
        evaluation-count: u0
      }
    )
    
    ;; Update course counter
    (var-set next-course-id new-course-id)
    
    ;; Return new course ID
    (ok new-course-id)
  )
)

;; Update instructor assignment for existing course
(define-public (update-course-instructor (course-id uint) (new-instructor principal))
  (begin
    ;; Only administrators can reassign instructors
    (asserts! (is-system-admin) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate course ID
    (asserts! (is-valid-course-id course-id) ERR-INVALID-COURSE-ID)
    
    ;; Update instructor if course exists
    (match (get-course-details course-id)
      course-data
        (begin
          ;; Update instructor assignment
          (map-set course-registry
            { course-id: course-id }
            (merge course-data
                   { instructor-address: new-instructor })
          )
          
          (ok true)
        )
      ERR-COURSE-DOES-NOT-EXIST
    )
  )
)

;; Toggle evaluation acceptance for a course
(define-public (set-evaluation-status (course-id uint) (is-active bool))
  (begin
    ;; Validate course ID
    (asserts! (is-valid-course-id course-id) ERR-INVALID-COURSE-ID)
    
    ;; Update evaluation status if authorized
    (match (get-course-details course-id)
      course-data
        (begin
          ;; Check management permissions
          (asserts! (can-manage-course course-id) ERR-INSUFFICIENT-PRIVILEGES)
          
          ;; Update evaluation status
          (map-set course-registry
            { course-id: course-id }
            (merge course-data 
                   { evaluation-active: is-active })
          )
          
          (ok true)
        )
      ERR-COURSE-DOES-NOT-EXIST
    )
  )
)

;; Enroll student in course for evaluation eligibility
(define-public (enroll-student (course-id uint) (student-principal principal))
  (let (
    (target-student (if (is-eq student-principal tx-sender) 
                       tx-sender 
                       student-principal))
  )
    ;; Validate course ID
    (asserts! (is-valid-course-id course-id) ERR-INVALID-COURSE-ID)
    
    ;; Verify course exists
    (asserts! (is-some (get-course-details course-id)) ERR-COURSE-DOES-NOT-EXIST)
    
    ;; Check management permissions
    (asserts! (can-manage-course course-id) ERR-INSUFFICIENT-PRIVILEGES)
    
    ;; Create enrollment record
    (map-set enrollment-registry
      { course-id: course-id, student-address: target-student }
      { is-enrolled: true }
    )
    
    (ok true)
  )
)

;; Remove student enrollment from course
(define-public (unenroll-student (course-id uint) (student-principal principal))
  (let (
    (target-student (if (is-eq student-principal tx-sender) 
                        tx-sender 
                        student-principal))
  )
    ;; Validate course ID
    (asserts! (is-valid-course-id course-id) ERR-INVALID-COURSE-ID)
    
    ;; Verify course exists
    (asserts! (is-some (get-course-details course-id)) ERR-COURSE-DOES-NOT-EXIST)
    
    ;; Check management permissions
    (asserts! (can-manage-course course-id) ERR-INSUFFICIENT-PRIVILEGES)
    
    ;; Update enrollment status
    (map-set enrollment-registry
      { course-id: course-id, student-address: target-student }
      { is-enrolled: false }
    )
    
    (ok true)
  )
)

;; Submit course evaluation with rating and feedback
(define-public (submit-course-evaluation 
                (course-id uint) 
                (rating uint) 
                (feedback (string-utf8 500)))
  (let (
    (course-info (get-course-details course-id))
    (existing-evaluation (get-student-evaluation course-id tx-sender))
    (current-analytics (map-get? course-analytics { course-id: course-id }))
  )
    ;; Validate course ID
    (asserts! (is-valid-course-id course-id) ERR-INVALID-COURSE-ID)
    
    ;; Verify course exists
    (asserts! (is-some course-info) ERR-COURSE-DOES-NOT-EXIST)
    
    ;; Check if evaluations are currently accepted
    (asserts! (get evaluation-active (unwrap-panic course-info)) 
             ERR-EVALUATION-PERIOD-CLOSED)
    
    ;; Verify student enrollment
    (asserts! (is-student-enrolled course-id tx-sender) 
             ERR-STUDENT-NOT-REGISTERED)
    
    ;; Validate rating range
    (asserts! (is-valid-rating rating) ERR-RATING-OUT-OF-BOUNDS)
    
    ;; Prevent duplicate submissions
    (asserts! (is-none existing-evaluation) ERR-DUPLICATE-EVALUATION-SUBMISSION)
    
    ;; Validate feedback content
    (asserts! (is-valid-feedback feedback) ERR-INVALID-INPUT-FORMAT)
    
    ;; Store evaluation submission
    (map-set evaluation-submissions
      { course-id: course-id, student-address: tx-sender }
      {
        rating-score: rating,
        feedback-text: feedback,
        submitted-at-block: block-height
      }
    )
    
    ;; Update course analytics
    (match current-analytics
      analytics-data
        (map-set course-analytics
          { course-id: course-id }
          {
            total-rating-points: (+ (get total-rating-points analytics-data) rating),
            evaluation-count: (+ (get evaluation-count analytics-data) u1)
          }
        )
      ;; Initialize analytics for first evaluation
      (map-set course-analytics
        { course-id: course-id }
        {
          total-rating-points: rating,
          evaluation-count: u1
        }
      )
    )
    
    (ok true)
  )
)

;; Get comprehensive course performance report
(define-read-only (get-course-performance-report (course-id uint))
  (let (
    (course-info (get-course-details course-id))
    (analytics-data (map-get? course-analytics { course-id: course-id }))
  )
    ;; Validate course ID
    (asserts! (is-valid-course-id course-id) ERR-INVALID-COURSE-ID)
    
    (match course-info
      course-details
        (match analytics-data
          analytics
            (ok {
              course-title: (get title course-details),
              instructor: (get instructor-address course-details),
              total-evaluations: (get evaluation-count analytics),
              average-rating: (get-course-average-rating course-id),
              total-rating-points: (get total-rating-points analytics)
            })
          (ok {
            course-title: (get title course-details),
            instructor: (get instructor-address course-details),
            total-evaluations: u0,
            average-rating: u0,
            total-rating-points: u0
          })
        )
      ERR-COURSE-DOES-NOT-EXIST
    )
  )
)