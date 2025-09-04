;; Axiom Archive Nexy - Decentralized Knowledge Preservation System
;; Enables secure academic manuscript cataloging with granular access controls
;; Built for distributed scholarly communication networks

;; Administrative Constants and System Error Definitions
(define-constant SYSTEM_OWNER tx-sender)
(define-constant ACCESS_DENIED_ERROR (err u305))
(define-constant TITLE_VALIDATION_ERROR (err u303))
(define-constant SIZE_VALIDATION_ERROR (err u304))
(define-constant UNAUTHORIZED_ACCESS_ERROR (err u300))
(define-constant MANUSCRIPT_NOT_FOUND_ERROR (err u301))
(define-constant DUPLICATE_MANUSCRIPT_ERROR (err u302))

;; Manuscript Registry Core Data Structures
(define-map scholarly-manuscripts
  { manuscript-identifier: uint }
  {
    manuscript-heading: (string-ascii 80),
    manuscript-creator: principal,
    manuscript-byte-size: uint,
    registration-height: uint,
    manuscript-summary: (string-ascii 256),
    manuscript-tags: (list 8 (string-ascii 40))
  }
)

;; Access Permission Tracking System
(define-map permission-ledger
  { manuscript-identifier: uint, academic-user: principal }
  { viewing-authorized: bool }
)

;; Global Sequence Counter for Unique Identification
(define-data-var next-manuscript-id uint u0)

;; Manuscript Existence Verification Utility
(define-private (manuscript-registered-check (manuscript-identifier uint))
  (is-some (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }))
)

;; Individual Tag Validation Function
(define-private (tag-format-valid (single-tag (string-ascii 40)))
  (and 
    (> (len single-tag) u0)
    (< (len single-tag) u41)
  )
)

;; Complete Tag List Validation System
(define-private (validate-complete-tag-list (tag-collection (list 8 (string-ascii 40))))
  (and
    (> (len tag-collection) u0)
    (<= (len tag-collection) u8)
    (is-eq (len (filter tag-format-valid tag-collection)) (len tag-collection))
  )
)

;; Authorship Verification Function
(define-private (verify-manuscript-ownership (manuscript-identifier uint) (potential-owner principal))
  (match (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier })
    manuscript-record (is-eq (get manuscript-creator manuscript-record) potential-owner)
    false
  )
)

;; Size Information Retrieval Helper
(define-private (extract-manuscript-size (manuscript-identifier uint))
  (default-to u0 
    (get manuscript-byte-size 
      (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier })
    )
  )
)

;; Comprehensive Input Validation Suite
(define-public (perform-submission-validation (heading (string-ascii 80)) (byte-size uint) (summary (string-ascii 256)) (tag-collection (list 8 (string-ascii 40))))
  (begin
    ;; Title boundary verification
    (asserts! (> (len heading) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len heading) u81) TITLE_VALIDATION_ERROR)

    ;; Size constraint validation
    (asserts! (> byte-size u0) SIZE_VALIDATION_ERROR)
    (asserts! (< byte-size u2000000000) SIZE_VALIDATION_ERROR)

    ;; Summary length boundary checks
    (asserts! (> (len summary) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len summary) u257) TITLE_VALIDATION_ERROR)

    ;; Tag collection structural validation
    (asserts! (validate-complete-tag-list tag-collection) TITLE_VALIDATION_ERROR)

    ;; Validation successfully completed
    (ok true)
  )
)

;; Primary Manuscript Registration Function
(define-public (submit-new-manuscript (heading (string-ascii 80)) (byte-size uint) (summary (string-ascii 256)) (tag-collection (list 8 (string-ascii 40))))
  (let
    (
      (new-manuscript-id (+ (var-get next-manuscript-id) u1))
    )
    ;; Complete input parameter validation
    (asserts! (> (len heading) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len heading) u81) TITLE_VALIDATION_ERROR)
    (asserts! (> byte-size u0) SIZE_VALIDATION_ERROR)
    (asserts! (< byte-size u2000000000) SIZE_VALIDATION_ERROR)
    (asserts! (> (len summary) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len summary) u257) TITLE_VALIDATION_ERROR)
    (asserts! (validate-complete-tag-list tag-collection) TITLE_VALIDATION_ERROR)

    ;; Insert new manuscript record into registry
    (map-insert scholarly-manuscripts
      { manuscript-identifier: new-manuscript-id }
      {
        manuscript-heading: heading,
        manuscript-creator: tx-sender,
        manuscript-byte-size: byte-size,
        registration-height: block-height,
        manuscript-summary: summary,
        manuscript-tags: tag-collection
      }
    )

    ;; Establish initial access permissions for creator
    (map-insert permission-ledger
      { manuscript-identifier: new-manuscript-id, academic-user: tx-sender }
      { viewing-authorized: true }
    )

    ;; Increment global manuscript counter
    (var-set next-manuscript-id new-manuscript-id)
    (ok new-manuscript-id)
  )
)

;; Alternative Registration Implementation with Enhanced Structure
(define-public (archive-scholarly-work (heading (string-ascii 80)) (byte-size uint) (summary (string-ascii 256)) (tag-collection (list 8 (string-ascii 40))))
  (let
    (
      (assigned-manuscript-id (+ (var-get next-manuscript-id) u1))
    )
    ;; Thorough parameter validation protocol
    (asserts! (> (len heading) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len heading) u81) TITLE_VALIDATION_ERROR)
    (asserts! (> byte-size u0) SIZE_VALIDATION_ERROR)
    (asserts! (< byte-size u2000000000) SIZE_VALIDATION_ERROR)
    (asserts! (> (len summary) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len summary) u257) TITLE_VALIDATION_ERROR)
    (asserts! (validate-complete-tag-list tag-collection) TITLE_VALIDATION_ERROR)

    ;; Store manuscript in academic repository
    (map-insert scholarly-manuscripts
      { manuscript-identifier: assigned-manuscript-id }
      {
        manuscript-heading: heading,
        manuscript-creator: tx-sender,
        manuscript-byte-size: byte-size,
        registration-height: block-height,
        manuscript-summary: summary,
        manuscript-tags: tag-collection
      }
    )

    ;; Initialize creator access permissions
    (map-insert permission-ledger
      { manuscript-identifier: assigned-manuscript-id, academic-user: tx-sender }
      { viewing-authorized: true }
    )

    ;; Update sequence tracking variable
    (var-set next-manuscript-id assigned-manuscript-id)
    (ok assigned-manuscript-id)
  )
)

;; Manuscript Metadata Modification Function
(define-public (modify-manuscript-details (manuscript-identifier uint) (updated-heading (string-ascii 80)) (updated-byte-size uint) (updated-summary (string-ascii 256)) (updated-tag-collection (list 8 (string-ascii 40))))
  (let
    (
      (existing-manuscript-data (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    ;; Confirm manuscript exists in system
    (asserts! (manuscript-registered-check manuscript-identifier) MANUSCRIPT_NOT_FOUND_ERROR)
    ;; Verify modification authority
    (asserts! (is-eq (get manuscript-creator existing-manuscript-data) tx-sender) ACCESS_DENIED_ERROR)

    ;; Validate all updated field parameters
    (asserts! (> (len updated-heading) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len updated-heading) u81) TITLE_VALIDATION_ERROR)
    (asserts! (> updated-byte-size u0) SIZE_VALIDATION_ERROR)
    (asserts! (< updated-byte-size u2000000000) SIZE_VALIDATION_ERROR)
    (asserts! (> (len updated-summary) u0) TITLE_VALIDATION_ERROR)
    (asserts! (< (len updated-summary) u257) TITLE_VALIDATION_ERROR)
    (asserts! (validate-complete-tag-list updated-tag-collection) TITLE_VALIDATION_ERROR)

    ;; Apply modifications while preserving immutable attributes
    (map-set scholarly-manuscripts
      { manuscript-identifier: manuscript-identifier }
      (merge existing-manuscript-data { 
        manuscript-heading: updated-heading, 
        manuscript-byte-size: updated-byte-size, 
        manuscript-summary: updated-summary, 
        manuscript-tags: updated-tag-collection 
      })
    )
    (ok true)
  )
)

;; Repository Removal Function
(define-public (remove-manuscript-from-archive (manuscript-identifier uint))
  (let
    (
      (target-manuscript-data (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    ;; Confirm manuscript existence
    (asserts! (manuscript-registered-check manuscript-identifier) MANUSCRIPT_NOT_FOUND_ERROR)
    ;; Verify removal authorization
    (asserts! (is-eq (get manuscript-creator target-manuscript-data) tx-sender) ACCESS_DENIED_ERROR)

    ;; Execute manuscript removal from repository
    (map-delete scholarly-manuscripts { manuscript-identifier: manuscript-identifier })
    (ok true)
  )
)

;; Summary Extraction Specialized Function
(define-public (extract-manuscript-summary (manuscript-identifier uint))
  (let
    (
      (manuscript-record (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    (ok (get manuscript-summary manuscript-record))
  )
)

;; Essential Information Retrieval Function
(define-public (get-basic-manuscript-info (manuscript-identifier uint))
  (let
    (
      (manuscript-record (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    ;; Return core identification data only
    (ok {
      manuscript-heading: (get manuscript-heading manuscript-record),
      manuscript-creator: (get manuscript-creator manuscript-record),
      manuscript-byte-size: (get manuscript-byte-size manuscript-record)
    })
  )
)

;; Minimal Data Retrieval for Performance Optimization
(define-public (get-manuscript-essentials (manuscript-identifier uint))
  (let
    (
      (manuscript-record (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    ;; Return only fundamental identification elements
    (ok {
      manuscript-heading: (get manuscript-heading manuscript-record),
      manuscript-creator: (get manuscript-creator manuscript-record)
    })
  )
)

;; Comprehensive Manuscript Data Retrieval
(define-public (fetch-complete-manuscript-data (manuscript-identifier uint))
  (let
    (
      (manuscript-record (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    ;; Return all available manuscript attributes
    (ok {
      heading: (get manuscript-heading manuscript-record),
      creator: (get manuscript-creator manuscript-record),
      byte-size: (get manuscript-byte-size manuscript-record),
      summary: (get manuscript-summary manuscript-record),
      tags: (get manuscript-tags manuscript-record)
    })
  )
)

;; User Interface Data Formatting Function
(define-public (format-manuscript-for-display (manuscript-identifier uint))
  (let
    (
      (manuscript-record (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    ;; Structure data for presentation layer
    (ok {
      display-title: "Academic Manuscript Information",
      manuscript-heading: (get manuscript-heading manuscript-record),
      manuscript-creator: (get manuscript-creator manuscript-record),
      manuscript-summary: (get manuscript-summary manuscript-record),
      manuscript-tags: (get manuscript-tags manuscript-record)
    })
  )
)

;; Interface Rendering Data Generator
(define-public (prepare-manuscript-view (manuscript-identifier uint))
  (let
    (
      (manuscript-record (unwrap! (map-get? scholarly-manuscripts { manuscript-identifier: manuscript-identifier }) MANUSCRIPT_NOT_FOUND_ERROR))
    )
    ;; Create structured presentation object
    (ok {
      heading: (get manuscript-heading manuscript-record),
      creator: (get manuscript-creator manuscript-record),
      byte-size: (get manuscript-byte-size manuscript-record),
      summary: (get manuscript-summary manuscript-record),
      tags: (get manuscript-tags manuscript-record)
    })
  )
)

