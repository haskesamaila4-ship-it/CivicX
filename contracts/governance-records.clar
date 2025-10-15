;; governance-records
;; A decentralized system for storing immutable governance data and civic records
;; Provides transparent, tamper-proof storage for government proceedings and decisions

;; Constants
(define-constant CONTRACT-ADMIN tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-RECORD-NOT-FOUND (err u301))
(define-constant ERR-INVALID-ENTITY (err u302))
(define-constant ERR-INVALID-CLASSIFICATION (err u303))
(define-constant ERR-RECORD-SEALED (err u304))
(define-constant ERR-INVALID-CATEGORY (err u305))
(define-constant ERR-DUPLICATE-RECORD (err u306))
(define-constant ERR-SYSTEM-PAUSED (err u307))

;; Record Categories
(define-constant CATEGORY-MEETING u1)
(define-constant CATEGORY-VOTE u2)
(define-constant CATEGORY-POLICY u3)
(define-constant CATEGORY-BUDGET u4)
(define-constant CATEGORY-REGULATORY u5)
(define-constant CATEGORY-ADMINISTRATIVE u6)
(define-constant CATEGORY-LEGISLATIVE u7)
(define-constant CATEGORY-JUDICIAL u8)

;; Classification Levels
(define-constant CLASS-PUBLIC u1)
(define-constant CLASS-RESTRICTED u2)
(define-constant CLASS-CONFIDENTIAL u3)
(define-constant CLASS-INTERNAL u4)

;; Record Status
(define-constant STATUS-DRAFT u1)
(define-constant STATUS-PUBLISHED u2)
(define-constant STATUS-ARCHIVED u3)
(define-constant STATUS-SEALED u4)

;; Data Variables
(define-data-var next-record-id uint u1)
(define-data-var total-records uint u0)
(define-data-var system-active bool true)
(define-data-var records-retention-period uint u52560) ;; ~1 year in blocks

;; Data Maps
;; Main governance records storage
(define-map governance-records
  { record-id: uint }
  {
    entity-id: uint,
    category: uint,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    content-hash: (string-ascii 64),
    timestamp: uint,
    author: principal,
    classification: uint,
    status: uint,
    public-access: bool,
    related-records: (list 10 uint),
    metadata: (string-ascii 512),
    approval-required: bool,
    approved-by: (optional principal),
    approval-timestamp: (optional uint)
  }
)

;; Index records by category for efficient querying
(define-map records-by-category
  { category: uint }
  { record-ids: (list 100 uint) }
)

;; Index records by entity for efficient querying
(define-map records-by-entity
  { entity-id: uint }
  { record-ids: (list 100 uint) }
)

;; Track record access logs for audit purposes
(define-map access-logs
  { record-id: uint, accessor: principal }
  { access-timestamp: uint, access-count: uint, access-type: uint }
)

;; Store document versions and amendments
(define-map record-versions
  { record-id: uint, version: uint }
  {
    content-hash: (string-ascii 64),
    version-timestamp: uint,
    version-author: principal,
    change-description: (string-ascii 256)
  }
)

;; Track record statistics
(define-map record-statistics
  { record-id: uint }
  {
    view-count: uint,
    last-accessed: uint,
    total-versions: uint,
    references-count: uint
  }
)

;; Store content integrity verification data
(define-map content-verification
  { content-hash: (string-ascii 64) }
  {
    verified: bool,
    verification-timestamp: uint,
    verifier: principal,
    original-filename: (string-ascii 128)
  }
)

;; Private Functions

;; Validate category
(define-private (is-valid-category (category uint))
  (and (>= category CATEGORY-MEETING) (<= category CATEGORY-JUDICIAL))
)

;; Validate classification level
(define-private (is-valid-classification (classification uint))
  (and (>= classification CLASS-PUBLIC) (<= classification CLASS-INTERNAL))
)

;; Validate record status
(define-private (is-valid-status (status uint))
  (and (>= status STATUS-DRAFT) (<= status STATUS-SEALED))
)

;; Check if user can access record based on classification
(define-private (can-access-record (classification uint) (is-entity-member bool))
  (or
    (is-eq classification CLASS-PUBLIC)
    (and is-entity-member (or (is-eq classification CLASS-RESTRICTED)
                              (is-eq classification CLASS-INTERNAL)))
    (is-eq tx-sender CONTRACT-ADMIN)
  )
)

;; Add record to category index
(define-private (add-to-category-index (category uint) (record-id uint))
  (let (
    (existing-records (default-to 
      (list) 
      (get record-ids (map-get? records-by-category { category: category }))
    ))
  )
    (match (as-max-len? (append existing-records record-id) u100)
      updated-list (begin
        (map-set records-by-category
          { category: category }
          { record-ids: updated-list }
        )
        (ok true)
      )
      (err u999)
    )
  )
)

;; Add record to entity index
(define-private (add-to-entity-index (entity-id uint) (record-id uint))
  (let (
    (existing-records (default-to 
      (list) 
      (get record-ids (map-get? records-by-entity { entity-id: entity-id }))
    ))
  )
    (match (as-max-len? (append existing-records record-id) u100)
      updated-list (begin
        (map-set records-by-entity
          { entity-id: entity-id }
          { record-ids: updated-list }
        )
        (ok true)
      )
      (err u999)
    )
  )
)

;; Update record statistics
(define-private (increment-view-count (record-id uint))
  (let (
    (current-stats (default-to 
      { view-count: u0, last-accessed: u0, total-versions: u1, references-count: u0 }
      (map-get? record-statistics { record-id: record-id })
    ))
  )
    (map-set record-statistics
      { record-id: record-id }
      (merge current-stats {
        view-count: (+ (get view-count current-stats) u1),
        last-accessed: stacks-block-height
      })
    )
  )
)

;; Log access for audit purposes
(define-private (log-record-access (record-id uint) (access-type uint))
  (let (
    (current-log (default-to 
      { access-timestamp: u0, access-count: u0, access-type: u0 }
      (map-get? access-logs { record-id: record-id, accessor: tx-sender })
    ))
  )
    (map-set access-logs
      { record-id: record-id, accessor: tx-sender }
      {
        access-timestamp: stacks-block-height,
        access-count: (+ (get access-count current-log) u1),
        access-type: access-type
      }
    )
  )
)

;; Public Functions

;; Create a new governance record
(define-public (create-record
  (entity-id uint)
  (category uint)
  (title (string-ascii 256))
  (description (string-ascii 1024))
  (content-hash (string-ascii 64))
  (classification uint)
  (public-access bool)
  (related-records (list 10 uint))
  (metadata (string-ascii 512))
)
  (let (
    (record-id (var-get next-record-id))
  )
    (asserts! (var-get system-active) ERR-SYSTEM-PAUSED)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (is-valid-classification classification) ERR-INVALID-CLASSIFICATION)
    (asserts! (> entity-id u0) ERR-INVALID-ENTITY)
    (asserts! (> (len title) u0) ERR-RECORD-NOT-FOUND)
    (asserts! (> (len content-hash) u0) ERR-RECORD-NOT-FOUND)
    
    ;; Create the governance record
    (map-set governance-records
      { record-id: record-id }
      {
        entity-id: entity-id,
        category: category,
        title: title,
        description: description,
        content-hash: content-hash,
        timestamp: stacks-block-height,
        author: tx-sender,
        classification: classification,
        status: STATUS-DRAFT,
        public-access: public-access,
        related-records: related-records,
        metadata: metadata,
        approval-required: (not (is-eq classification CLASS-PUBLIC)),
        approved-by: none,
        approval-timestamp: none
      }
    )
    
    ;; Initialize record statistics
    (map-set record-statistics
      { record-id: record-id }
      { view-count: u0, last-accessed: stacks-block-height, total-versions: u1, references-count: u0 }
    )
    
    ;; Add to indexes
    (try! (add-to-category-index category record-id))
    (try! (add-to-entity-index entity-id record-id))
    
    ;; Update counters
    (var-set next-record-id (+ record-id u1))
    (var-set total-records (+ (var-get total-records) u1))
    
    ;; Log the creation
    (log-record-access record-id u1) ;; Creation type
    
    (ok record-id)
  )
)

;; Publish a draft record (make it official)
(define-public (publish-record (record-id uint))
  (let (
    (record (unwrap! (map-get? governance-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
  )
    (asserts! (var-get system-active) ERR-SYSTEM-PAUSED)
    (asserts! (is-eq (get status record) STATUS-DRAFT) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq (get author record) tx-sender)
                  (is-eq tx-sender CONTRACT-ADMIN)) ERR-NOT-AUTHORIZED)
    
    ;; Update status to published
    (map-set governance-records
      { record-id: record-id }
      (merge record {
        status: STATUS-PUBLISHED,
        approved-by: (some tx-sender),
        approval-timestamp: (some stacks-block-height)
      })
    )
    
    ;; Log the publication
    (log-record-access record-id u2) ;; Publication type
    
    (ok true)
  )
)

;; Create a new version of an existing record
(define-public (create-record-version
  (record-id uint)
  (new-content-hash (string-ascii 64))
  (change-description (string-ascii 256))
)
  (let (
    (record (unwrap! (map-get? governance-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
    (current-stats (unwrap! (map-get? record-statistics { record-id: record-id }) ERR-RECORD-NOT-FOUND))
    (new-version (+ (get total-versions current-stats) u1))
  )
    (asserts! (var-get system-active) ERR-SYSTEM-PAUSED)
    (asserts! (or (is-eq (get author record) tx-sender)
                  (is-eq tx-sender CONTRACT-ADMIN)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status record) STATUS-SEALED)) ERR-RECORD-SEALED)
    
    ;; Store the new version
    (map-set record-versions
      { record-id: record-id, version: new-version }
      {
        content-hash: new-content-hash,
        version-timestamp: stacks-block-height,
        version-author: tx-sender,
        change-description: change-description
      }
    )
    
    ;; Update the main record with new content hash
    (map-set governance-records
      { record-id: record-id }
      (merge record { content-hash: new-content-hash })
    )
    
    ;; Update statistics
    (map-set record-statistics
      { record-id: record-id }
      (merge current-stats {
        total-versions: new-version,
        last-accessed: stacks-block-height
      })
    )
    
    ;; Log the version creation
    (log-record-access record-id u3) ;; Version creation type
    
    (ok new-version)
  )
)

;; Verify document content integrity
(define-public (verify-content
  (content-hash (string-ascii 64))
  (original-filename (string-ascii 128))
)
  (begin
    (asserts! (var-get system-active) ERR-SYSTEM-PAUSED)
    
    ;; Store verification data
    (map-set content-verification
      { content-hash: content-hash }
      {
        verified: true,
        verification-timestamp: stacks-block-height,
        verifier: tx-sender,
        original-filename: original-filename
      }
    )
    
    (ok true)
  )
)

;; Archive a record (change status but keep accessible)
(define-public (archive-record (record-id uint))
  (let (
    (record (unwrap! (map-get? governance-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
  )
    (asserts! (var-get system-active) ERR-SYSTEM-PAUSED)
    (asserts! (or (is-eq (get author record) tx-sender)
                  (is-eq tx-sender CONTRACT-ADMIN)) ERR-NOT-AUTHORIZED)
    
    ;; Update status to archived
    (map-set governance-records
      { record-id: record-id }
      (merge record { status: STATUS-ARCHIVED })
    )
    
    ;; Log the archival
    (log-record-access record-id u4) ;; Archive type
    
    (ok true)
  )
)

;; Emergency system pause (admin only)
(define-public (pause-system)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (var-set system-active false)
    (ok true)
  )
)

;; Resume system operations (admin only)
(define-public (resume-system)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (var-set system-active true)
    (ok true)
  )
)

;; Read-Only Functions

;; Get record by ID
(define-read-only (get-record (record-id uint))
  (match (map-get? governance-records { record-id: record-id })
    record (begin
      ;; Only return if user can access based on classification
      (if (can-access-record (get classification record) false)
        (begin
          ;; Increment view count (note: this is read-only, so we can't actually increment)
          (some record)
        )
        none
      )
    )
    none
  )
)

;; Get records by category
(define-read-only (get-records-by-category (category uint))
  (map-get? records-by-category { category: category })
)

;; Get records by entity
(define-read-only (get-records-by-entity (entity-id uint))
  (map-get? records-by-entity { entity-id: entity-id })
)

;; Get record statistics
(define-read-only (get-record-statistics (record-id uint))
  (map-get? record-statistics { record-id: record-id })
)

;; Get specific record version
(define-read-only (get-record-version (record-id uint) (version uint))
  (map-get? record-versions { record-id: record-id, version: version })
)

;; Verify document hash
(define-read-only (get-content-verification (content-hash (string-ascii 64)))
  (map-get? content-verification { content-hash: content-hash })
)

;; Get access log for a record and user
(define-read-only (get-access-log (record-id uint) (accessor principal))
  (map-get? access-logs { record-id: record-id, accessor: accessor })
)

;; Get total number of records
(define-read-only (get-total-records)
  (var-get total-records)
)

;; Get next record ID
(define-read-only (get-next-record-id)
  (var-get next-record-id)
)

;; Check if system is active
(define-read-only (is-system-active)
  (var-get system-active)
)

;; Get contract admin
(define-read-only (get-contract-admin)
  CONTRACT-ADMIN
)

