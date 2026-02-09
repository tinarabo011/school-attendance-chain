;; School Attendance Chain Smart Contract
;; Manages student attendance records and academic performance on blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-student-not-found (err u102))
(define-constant err-school-not-found (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-data (err u105))
(define-constant err-attendance-not-found (err u106))
(define-constant err-grade-not-found (err u107))
(define-constant err-invalid-grade (err u108))
(define-constant err-invalid-status (err u109))

;; Attendance status codes
(define-constant status-present u1)
(define-constant status-absent u2)
(define-constant status-late u3)
(define-constant status-excused u4)
(define-constant status-early-departure u5)

;; Data Variables
(define-data-var school-counter uint u0)
(define-data-var student-counter uint u0)
(define-data-var attendance-counter uint u0)
(define-data-var grade-counter uint u0)
(define-data-var course-counter uint u0)

;; Data Maps

;; School registration map
(define-map schools
  { school-id: uint }
  {
    name: (string-ascii 100),
    admin: principal,
    is-active: bool,
    created-at: uint
  }
)

;; School administrators
(define-map school-admins
  { admin: principal }
  { school-id: uint, authorized: bool }
)

;; Teacher authorization
(define-map teachers
  { teacher: principal }
  { school-id: uint, authorized: bool }
)

;; Student records
(define-map students
  { student-id: uint }
  {
    student-address: principal,
    school-id: uint,
    full-name: (string-ascii 100),
    grade-level: uint,
    enrollment-date: uint,
    is-active: bool,
    parent-contact: (optional principal)
  }
)

;; Student lookup by principal
(define-map student-lookup
  { student-address: principal }
  { student-id: uint }
)

;; Attendance records
(define-map attendance-records
  { attendance-id: uint }
  {
    student-id: uint,
    school-id: uint,
    date: uint,
    status: uint,
    recorded-by: principal,
    notes: (string-ascii 200),
    timestamp: uint
  }
)

;; Course definitions
(define-map courses
  { course-id: uint }
  {
    school-id: uint,
    course-name: (string-ascii 100),
    teacher: principal,
    credits: uint,
    is-active: bool
  }
)

;; Academic grades
(define-map academic-grades
  { grade-id: uint }
  {
    student-id: uint,
    course-id: uint,
    grade-value: uint,
    max-grade: uint,
    grade-type: (string-ascii 50),
    semester: uint,
    recorded-by: principal,
    timestamp: uint,
    notes: (string-ascii 200)
  }
)

;; Attendance statistics cache
(define-map attendance-stats
  { student-id: uint, period: uint }
  {
    total-days: uint,
    present-days: uint,
    absent-days: uint,
    late-days: uint,
    excused-days: uint
  }
)

;; Student-course enrollment
(define-map student-courses
  { student-id: uint, course-id: uint }
  { enrolled: bool, enrollment-date: uint }
)

;; Read-only functions

;; Get school details
(define-read-only (get-school (school-id uint))
  (map-get? schools { school-id: school-id })
)

;; Get student details
(define-read-only (get-student (student-id uint))
  (map-get? students { student-id: student-id })
)

;; Get student by address
(define-read-only (get-student-by-address (student-address principal))
  (match (map-get? student-lookup { student-address: student-address })
    lookup (map-get? students { student-id: (get student-id lookup) })
    none
  )
)

;; Get attendance record
(define-read-only (get-attendance (attendance-id uint))
  (map-get? attendance-records { attendance-id: attendance-id })
)

;; Get grade record
(define-read-only (get-grade (grade-id uint))
  (map-get? academic-grades { grade-id: grade-id })
)

;; Get course details
(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

;; Get attendance statistics
(define-read-only (get-attendance-stats (student-id uint) (period uint))
  (map-get? attendance-stats { student-id: student-id, period: period })
)

;; Check if principal is school admin
(define-read-only (is-school-admin (admin principal))
  (default-to false (get authorized (map-get? school-admins { admin: admin })))
)

;; Check if principal is authorized teacher
(define-read-only (is-teacher (teacher principal))
  (default-to false (get authorized (map-get? teachers { teacher: teacher })))
)

;; Check if student is enrolled in course
(define-read-only (is-student-enrolled (student-id uint) (course-id uint))
  (default-to false (get enrolled (map-get? student-courses { student-id: student-id, course-id: course-id })))
)

;; Get current counters
(define-read-only (get-school-count)
  (var-get school-counter)
)

(define-read-only (get-student-count)
  (var-get student-counter)
)

(define-read-only (get-attendance-count)
  (var-get attendance-counter)
)

(define-read-only (get-grade-count)
  (var-get grade-counter)
)

(define-read-only (get-course-count)
  (var-get course-counter)
)

;; Private helper functions

;; Validate attendance status
(define-private (is-valid-status (status uint))
  (or (is-eq status status-present)
      (is-eq status status-absent)
      (is-eq status status-late)
      (is-eq status status-excused)
      (is-eq status status-early-departure))
)

;; Public functions

;; Register a new school
(define-public (register-school (name (string-ascii 100)) (admin principal))
  (let
    (
      (new-school-id (+ (var-get school-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len name) u0) err-invalid-data)
    
    (map-set schools
      { school-id: new-school-id }
      {
        name: name,
        admin: admin,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    
    (map-set school-admins
      { admin: admin }
      { school-id: new-school-id, authorized: true }
    )
    
    (var-set school-counter new-school-id)
    (ok new-school-id)
  )
)

;; Add teacher authorization
(define-public (add-teacher (teacher principal) (school-id uint))
  (let
    (
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
    )
    (asserts! (is-some caller-admin-info) err-not-authorized)
    (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) school-id) err-not-authorized)
    (asserts! (is-some (map-get? schools { school-id: school-id })) err-school-not-found)
    
    (map-set teachers
      { teacher: teacher }
      { school-id: school-id, authorized: true }
    )
    (ok true)
  )
)

;; Enroll a student
(define-public (enroll-student 
    (student-address principal)
    (school-id uint)
    (full-name (string-ascii 100))
    (grade-level uint)
    (parent-contact (optional principal)))
  (let
    (
      (new-student-id (+ (var-get student-counter) u1))
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
    )
    (asserts! (is-some caller-admin-info) err-not-authorized)
    (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) school-id) err-not-authorized)
    (asserts! (is-some (map-get? schools { school-id: school-id })) err-school-not-found)
    (asserts! (is-none (map-get? student-lookup { student-address: student-address })) err-already-exists)
    (asserts! (> (len full-name) u0) err-invalid-data)
    
    (map-set students
      { student-id: new-student-id }
      {
        student-address: student-address,
        school-id: school-id,
        full-name: full-name,
        grade-level: grade-level,
        enrollment-date: stacks-block-height,
        is-active: true,
        parent-contact: parent-contact
      }
    )
    
    (map-set student-lookup
      { student-address: student-address }
      { student-id: new-student-id }
    )
    
    (var-set student-counter new-student-id)
    (ok new-student-id)
  )
)

;; Record attendance
(define-public (record-attendance
    (student-id uint)
    (date uint)
    (status uint)
    (notes (string-ascii 200)))
  (let
    (
      (new-attendance-id (+ (var-get attendance-counter) u1))
      (student-info (map-get? students { student-id: student-id }))
      (teacher-info (map-get? teachers { teacher: tx-sender }))
    )
    (asserts! (is-some student-info) err-student-not-found)
    (asserts! (or (is-some teacher-info) (is-school-admin tx-sender)) err-not-authorized)
    (asserts! (is-valid-status status) err-invalid-status)
    
    (let
      (
        (school-id (get school-id (unwrap-panic student-info)))
      )
      (if (is-some teacher-info)
        (asserts! (is-eq (get school-id (unwrap-panic teacher-info)) school-id) err-not-authorized)
        true
      )
      
      (map-set attendance-records
        { attendance-id: new-attendance-id }
        {
          student-id: student-id,
          school-id: school-id,
          date: date,
          status: status,
          recorded-by: tx-sender,
          notes: notes,
          timestamp: stacks-block-height
        }
      )
      
      (var-set attendance-counter new-attendance-id)
      (ok new-attendance-id)
    )
  )
)

;; Create a course
(define-public (create-course
    (school-id uint)
    (course-name (string-ascii 100))
    (teacher principal)
    (credits uint))
  (let
    (
      (new-course-id (+ (var-get course-counter) u1))
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
    )
    (asserts! (is-some caller-admin-info) err-not-authorized)
    (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) school-id) err-not-authorized)
    (asserts! (is-some (map-get? schools { school-id: school-id })) err-school-not-found)
    (asserts! (> (len course-name) u0) err-invalid-data)
    
    (map-set courses
      { course-id: new-course-id }
      {
        school-id: school-id,
        course-name: course-name,
        teacher: teacher,
        credits: credits,
        is-active: true
      }
    )
    
    (var-set course-counter new-course-id)
    (ok new-course-id)
  )
)

;; Enroll student in course
(define-public (enroll-student-in-course (student-id uint) (course-id uint))
  (let
    (
      (student-info (map-get? students { student-id: student-id }))
      (course-info (map-get? courses { course-id: course-id }))
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
    )
    (asserts! (is-some student-info) err-student-not-found)
    (asserts! (is-some course-info) err-invalid-data)
    (asserts! (is-some caller-admin-info) err-not-authorized)
    
    (let
      (
        (student-school-id (get school-id (unwrap-panic student-info)))
        (course-school-id (get school-id (unwrap-panic course-info)))
      )
      (asserts! (is-eq student-school-id course-school-id) err-not-authorized)
      (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) student-school-id) err-not-authorized)
      
      (map-set student-courses
        { student-id: student-id, course-id: course-id }
        { enrolled: true, enrollment-date: stacks-block-height }
      )
      (ok true)
    )
  )
)

;; Record academic grade
(define-public (record-grade
    (student-id uint)
    (course-id uint)
    (grade-value uint)
    (max-grade uint)
    (grade-type (string-ascii 50))
    (semester uint)
    (notes (string-ascii 200)))
  (let
    (
      (new-grade-id (+ (var-get grade-counter) u1))
      (student-info (map-get? students { student-id: student-id }))
      (course-info (map-get? courses { course-id: course-id }))
      (teacher-info (map-get? teachers { teacher: tx-sender }))
    )
    (asserts! (is-some student-info) err-student-not-found)
    (asserts! (is-some course-info) err-invalid-data)
    (asserts! (<= grade-value max-grade) err-invalid-grade)
    (asserts! (> max-grade u0) err-invalid-grade)
    (asserts! (or (is-some teacher-info) (is-school-admin tx-sender)) err-not-authorized)
    (asserts! (is-student-enrolled student-id course-id) err-not-authorized)
    
    (let
      (
        (course-teacher (get teacher (unwrap-panic course-info)))
      )
      (if (is-some teacher-info)
        (asserts! (is-eq tx-sender course-teacher) err-not-authorized)
        true
      )
      
      (map-set academic-grades
        { grade-id: new-grade-id }
        {
          student-id: student-id,
          course-id: course-id,
          grade-value: grade-value,
          max-grade: max-grade,
          grade-type: grade-type,
          semester: semester,
          recorded-by: tx-sender,
          timestamp: stacks-block-height,
          notes: notes
        }
      )
      
      (var-set grade-counter new-grade-id)
      (ok new-grade-id)
    )
  )
)

;; Update attendance statistics
(define-public (update-attendance-stats
    (student-id uint)
    (period uint)
    (total-days uint)
    (present-days uint)
    (absent-days uint)
    (late-days uint)
    (excused-days uint))
  (let
    (
      (student-info (map-get? students { student-id: student-id }))
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
    )
    (asserts! (is-some student-info) err-student-not-found)
    (asserts! (is-some caller-admin-info) err-not-authorized)
    
    (let
      (
        (student-school-id (get school-id (unwrap-panic student-info)))
      )
      (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) student-school-id) err-not-authorized)
      
      (map-set attendance-stats
        { student-id: student-id, period: period }
        {
          total-days: total-days,
          present-days: present-days,
          absent-days: absent-days,
          late-days: late-days,
          excused-days: excused-days
        }
      )
      (ok true)
    )
  )
)

;; Deactivate student
(define-public (deactivate-student (student-id uint))
  (let
    (
      (student-info (map-get? students { student-id: student-id }))
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
    )
    (asserts! (is-some student-info) err-student-not-found)
    (asserts! (is-some caller-admin-info) err-not-authorized)
    
    (let
      (
        (student-data (unwrap-panic student-info))
        (student-school-id (get school-id student-data))
      )
      (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) student-school-id) err-not-authorized)
      
      (map-set students
        { student-id: student-id }
        (merge student-data { is-active: false })
      )
      (ok true)
    )
  )
)

;; Deactivate course
(define-public (deactivate-course (course-id uint))
  (let
    (
      (course-info (map-get? courses { course-id: course-id }))
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
    )
    (asserts! (is-some course-info) err-invalid-data)
    (asserts! (is-some caller-admin-info) err-not-authorized)
    
    (let
      (
        (course-data (unwrap-panic course-info))
        (course-school-id (get school-id course-data))
      )
      (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) course-school-id) err-not-authorized)
      
      (map-set courses
        { course-id: course-id }
        (merge course-data { is-active: false })
      )
      (ok true)
    )
  )
)

;; Remove teacher authorization
(define-public (remove-teacher (teacher principal) (school-id uint))
  (let
    (
      (caller-admin-info (map-get? school-admins { admin: tx-sender }))
      (teacher-info (map-get? teachers { teacher: teacher }))
    )
    (asserts! (is-some caller-admin-info) err-not-authorized)
    (asserts! (is-some teacher-info) err-not-authorized)
    (asserts! (is-eq (get school-id (unwrap-panic caller-admin-info)) school-id) err-not-authorized)
    (asserts! (is-eq (get school-id (unwrap-panic teacher-info)) school-id) err-not-authorized)
    
    (map-set teachers
      { teacher: teacher }
      { school-id: school-id, authorized: false }
    )
    (ok true)
  )
)

;; title: attendance-records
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

