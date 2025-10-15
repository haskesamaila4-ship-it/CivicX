;; civic-registry
;; A decentralized registry for managing civic entities, their permissions, and governance roles
;; Handles government entity registration, verification, and access control management

;; Constants
(define-constant CONTRACT-ADMIN tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-ENTITY-NOT-FOUND (err u401))
(define-constant ERR-ALREADY-REGISTERED (err u402))
(define-constant ERR-INVALID-ENTITY-TYPE (err u403))
(define-constant ERR-VERIFICATION-REQUIRED (err u404))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u405))
(define-constant ERR-ENTITY-SUSPENDED (err u406))
(define-constant ERR-INVALID-JURISDICTION (err u407))
(define-constant ERR-REGISTRY-PAUSED (err u408))

;; Entity Types
(define-constant ENTITY-DEPARTMENT u1)
(define-constant ENTITY-AGENCY u2)
(define-constant ENTITY-OFFICE u3)
(define-constant ENTITY-COMMITTEE u4)
(define-constant ENTITY-COURT u5)
(define-constant ENTITY-LEGISLATURE u6)
(define-constant ENTITY-EXECUTIVE u7)
(define-constant ENTITY-MUNICIPAL u8)
(define-constant ENTITY-WATER-UTILITY u9)
(define-constant ENTITY-CONSERVATION-PROGRAM u10)
(define-constant ENTITY-ENVIRONMENTAL-AGENCY u11)

;; Permission Levels
(define-constant PERM-READ u1)
(define-constant PERM-CREATE u2)
(define-constant PERM-UPDATE u4)
(define-constant PERM-APPROVE u8)
(define-constant PERM-ADMIN u16)

;; Entity Status
(define-constant STATUS-PENDING u1)
(define-constant STATUS-VERIFIED u2)
(define-constant STATUS-ACTIVE u3)
(define-constant STATUS-SUSPENDED u4)
(define-constant STATUS-REVOKED u5)

;; Verification Types
(define-constant VERIFY-MANUAL u1)
(define-constant VERIFY-AUTOMATIC u2)
(define-constant VERIFY-PEER u3)

;; Data Variables
(define-data-var next-entity-id uint u1)
(define-data-var total-entities uint u0)
(define-data-var verified-entities uint u0)
(define-data-var registry-active bool true)
(define-data-var verification-required bool true)

;; Data Maps
;; Main civic entity registry
(define-map civic-entities
  { entity-id: uint }
  {
    name: (string-ascii 256),
    entity-type: uint,
    jurisdiction: (string-ascii 128),
    description: (string-ascii 512),
    contact-info: (string-ascii 256),
    website: (string-ascii 128),
    registration-height: uint,
    registrar: principal,
    status: uint,
    permissions: uint,
    verification-type: uint,
    verified-by: (optional principal),
    verification-timestamp: (optional uint),
    last-activity: uint,
    parent-entity: (optional uint),
    sub-entities: (list 20 uint)
  }
)

;; Map principals to their entity memberships
(define-map entity-members
  { entity-id: uint, member: principal }
  {
    role: (string-ascii 64),
    permissions: uint,
    assigned-height: uint,
    assigned-by: principal,
    active: bool,
    temporary: bool,
    expires-at: (optional uint)
  }
)

;; Track entity verification requests
(define-map verification-requests
  { entity-id: uint }
  {
    requested-height: uint,
    requested-by: principal,
    documentation: (string-ascii 512),
    endorsements: uint,
    status: uint,
    reviewed-by: (optional principal),
    review-notes: (string-ascii 256)
  }
)

;; Store entity performance metrics
(define-map entity-metrics
  { entity-id: uint }
  {
    records-created: uint,
    records-approved: uint,
    last-record-height: uint,
    compliance-score: uint,
    audit-failures: uint,
    public-engagement: uint
  }
)

;; Track entity relationships and hierarchies
(define-map entity-relationships
  { parent-entity: uint, child-entity: uint }
  {
    relationship-type: uint,
    established-height: uint,
    established-by: principal,
    active: bool
  }
)

;; Store jurisdiction boundaries and rules
(define-map jurisdictions
  { jurisdiction-code: (string-ascii 128) }
  {
    name: (string-ascii 256),
    level: uint, ;; Federal=1, State=2, County=3, City=4
    parent-jurisdiction: (string-ascii 128),
    population: uint,
    area-code: (string-ascii 16),
    contact-entity: (optional uint)
  }
)

;; Track administrative actions for audit
(define-map admin-actions
  { action-id: uint }
  {
    action-type: uint,
    entity-id: uint,
    admin: principal,
    timestamp: uint,
    description: (string-ascii 256),
    affected-principal: (optional principal)
  }
)

;; Private Functions

;; Validate entity type
(define-private (is-valid-entity-type (entity-type uint))
  (and (>= entity-type ENTITY-DEPARTMENT) (<= entity-type ENTITY-ENVIRONMENTAL-AGENCY))
)

;; Validate entity status
(define-private (is-valid-status (status uint))
  (and (>= status STATUS-PENDING) (<= status STATUS-REVOKED))
)

;; Check if entity has sufficient permissions
(define-private (has-permission (entity-id uint) (required-permission uint))
  (match (map-get? civic-entities { entity-id: entity-id })
    entity (>= (bit-and (get permissions entity) required-permission) required-permission)
    false
  )
)

;; Check if principal is member of entity with sufficient permissions
(define-private (is-authorized-member (entity-id uint) (member principal) (required-permission uint))
  (match (map-get? entity-members { entity-id: entity-id, member: member })
    membership (and 
      (get active membership)
      (>= (bit-and (get permissions membership) required-permission) required-permission)
      (or (is-none (get expires-at membership))
          (< stacks-block-height (unwrap! (get expires-at membership) false)))
    )
    false
  )
)

;; Calculate entity compliance score
(define-private (calculate-compliance-score (records-created uint) (audit-failures uint) (public-engagement uint))
  (if (is-eq records-created u0)
    u500 ;; Default neutral score
    (let (
      (base-score u1000)
      (failure-penalty (* audit-failures u100))
      (engagement-bonus (if (< (* public-engagement u10) u200) (* public-engagement u10) u200))
    )
      (if (>= base-score (+ failure-penalty engagement-bonus))
        (+ (- base-score failure-penalty) engagement-bonus)
        u0
      )
    )
  )
)

;; Update entity metrics
(define-private (update-entity-metrics (entity-id uint) (metric-type uint) (increment uint))
  (let (
    (current-metrics (default-to 
      { records-created: u0, records-approved: u0, last-record-height: u0, 
        compliance-score: u500, audit-failures: u0, public-engagement: u0 }
      (map-get? entity-metrics { entity-id: entity-id })
    ))
  )
    (map-set entity-metrics
      { entity-id: entity-id }
      (merge current-metrics {
        records-created: (if (is-eq metric-type u1) 
          (+ (get records-created current-metrics) increment)
          (get records-created current-metrics)
        ),
        records-approved: (if (is-eq metric-type u2)
          (+ (get records-approved current-metrics) increment)
          (get records-approved current-metrics)
        ),
        public-engagement: (if (is-eq metric-type u3)
          (+ (get public-engagement current-metrics) increment)
          (get public-engagement current-metrics)
        ),
        last-record-height: (if (or (is-eq metric-type u1) (is-eq metric-type u2))
          stacks-block-height
          (get last-record-height current-metrics)
        ),
        compliance-score: (calculate-compliance-score
          (get records-created current-metrics)
          (get audit-failures current-metrics)
          (get public-engagement current-metrics)
        )
      })
    )
  )
)

;; Log administrative actions
(define-private (log-admin-action (action-type uint) (entity-id uint) (description (string-ascii 256)) (affected-principal (optional principal)))
  (let (
    (action-id (+ (* entity-id u1000) stacks-block-height)) ;; Simple ID generation
  )
    (map-set admin-actions
      { action-id: action-id }
      {
        action-type: action-type,
        entity-id: entity-id,
        admin: tx-sender,
        timestamp: stacks-block-height,
        description: description,
        affected-principal: affected-principal
      }
    )
  )
)

;; Public Functions

;; Register a new civic entity
(define-public (register-entity
  (name (string-ascii 256))
  (entity-type uint)
  (jurisdiction (string-ascii 128))
  (description (string-ascii 512))
  (contact-info (string-ascii 256))
  (website (string-ascii 128))
)
  (let (
    (entity-id (var-get next-entity-id))
  )
    (asserts! (var-get registry-active) ERR-REGISTRY-PAUSED)
    (asserts! (is-valid-entity-type entity-type) ERR-INVALID-ENTITY-TYPE)
    (asserts! (> (len name) u0) ERR-ENTITY-NOT-FOUND)
    (asserts! (> (len jurisdiction) u0) ERR-INVALID-JURISDICTION)
    
    ;; Create the civic entity
    (map-set civic-entities
      { entity-id: entity-id }
      {
        name: name,
        entity-type: entity-type,
        jurisdiction: jurisdiction,
        description: description,
        contact-info: contact-info,
        website: website,
        registration-height: stacks-block-height,
        registrar: tx-sender,
        status: (if (var-get verification-required) STATUS-PENDING STATUS-ACTIVE),
        permissions: PERM-READ, ;; Default read permissions
        verification-type: VERIFY-MANUAL,
        verified-by: none,
        verification-timestamp: none,
        last-activity: stacks-block-height,
        parent-entity: none,
        sub-entities: (list)
      }
    )
    
    ;; Initialize entity metrics
    (map-set entity-metrics
      { entity-id: entity-id }
      { records-created: u0, records-approved: u0, last-record-height: u0,
        compliance-score: u500, audit-failures: u0, public-engagement: u0 }
    )
    
    ;; Add registrar as initial admin member
    (map-set entity-members
      { entity-id: entity-id, member: tx-sender }
      {
        role: "Administrator",
        permissions: (bit-or PERM-READ (bit-or PERM-CREATE PERM-ADMIN)),
        assigned-height: stacks-block-height,
        assigned-by: tx-sender,
        active: true,
        temporary: false,
        expires-at: none
      }
    )
    
    ;; Update counters
    (var-set next-entity-id (+ entity-id u1))
    (var-set total-entities (+ (var-get total-entities) u1))
    
    ;; Log the registration
    (log-admin-action u1 entity-id "Entity registered" none)
    
    (ok entity-id)
  )
)

;; Request verification for an entity
(define-public (request-verification
  (entity-id uint)
  (documentation (string-ascii 512))
)
  (let (
    (entity (unwrap! (map-get? civic-entities { entity-id: entity-id }) ERR-ENTITY-NOT-FOUND))
  )
    (asserts! (var-get registry-active) ERR-REGISTRY-PAUSED)
    (asserts! (is-eq (get status entity) STATUS-PENDING) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-member entity-id tx-sender PERM-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? verification-requests { entity-id: entity-id })) ERR-ALREADY-REGISTERED)
    
    ;; Create verification request
    (map-set verification-requests
      { entity-id: entity-id }
      {
        requested-height: stacks-block-height,
        requested-by: tx-sender,
        documentation: documentation,
        endorsements: u0,
        status: STATUS-PENDING,
        reviewed-by: none,
        review-notes: ""
      }
    )
    
    ;; Log the request
    (log-admin-action u2 entity-id "Verification requested" (some tx-sender))
    
    (ok true)
  )
)

;; Verify an entity (admin or authorized verifier only)
(define-public (verify-entity
  (entity-id uint)
  (verification-type uint)
  (review-notes (string-ascii 256))
)
  (let (
    (entity (unwrap! (map-get? civic-entities { entity-id: entity-id }) ERR-ENTITY-NOT-FOUND))
    (verification-request (map-get? verification-requests { entity-id: entity-id }))
  )
    (asserts! (var-get registry-active) ERR-REGISTRY-PAUSED)
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED) ;; Only admin can verify for now
    (asserts! (is-eq (get status entity) STATUS-PENDING) ERR-NOT-AUTHORIZED)
    
    ;; Update entity status to verified
    (map-set civic-entities
      { entity-id: entity-id }
      (merge entity {
        status: STATUS-VERIFIED,
        verification-type: verification-type,
        verified-by: (some tx-sender),
        verification-timestamp: (some stacks-block-height),
        permissions: (bit-or (get permissions entity) (bit-or PERM-CREATE PERM-UPDATE))
      })
    )
    
    ;; Remove verification request if it exists
    (if (is-some verification-request)
      (map-delete verification-requests { entity-id: entity-id })
      true
    )
    
    ;; Update verified entities counter
    (var-set verified-entities (+ (var-get verified-entities) u1))
    
    ;; Log the verification
    (log-admin-action u3 entity-id review-notes (some tx-sender))
    
    (ok true)
  )
)

;; Add a member to an entity
(define-public (add-entity-member
  (entity-id uint)
  (member principal)
  (role (string-ascii 64))
  (permissions uint)
  (temporary bool)
  (expires-at (optional uint))
)
  (let (
    (entity (unwrap! (map-get? civic-entities { entity-id: entity-id }) ERR-ENTITY-NOT-FOUND))
  )
    (asserts! (var-get registry-active) ERR-REGISTRY-PAUSED)
    (asserts! (>= (get status entity) STATUS-VERIFIED) ERR-VERIFICATION-REQUIRED)
    (asserts! (is-authorized-member entity-id tx-sender PERM-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? entity-members { entity-id: entity-id, member: member })) ERR-ALREADY-REGISTERED)
    
    ;; Add the member
    (map-set entity-members
      { entity-id: entity-id, member: member }
      {
        role: role,
        permissions: permissions,
        assigned-height: stacks-block-height,
        assigned-by: tx-sender,
        active: true,
        temporary: temporary,
        expires-at: expires-at
      }
    )
    
    ;; Log the member addition
    (log-admin-action u4 entity-id "Member added" (some member))
    
    (ok true)
  )
)

;; Update entity permissions
(define-public (update-entity-permissions
  (entity-id uint)
  (new-permissions uint)
)
  (let (
    (entity (unwrap! (map-get? civic-entities { entity-id: entity-id }) ERR-ENTITY-NOT-FOUND))
  )
    (asserts! (var-get registry-active) ERR-REGISTRY-PAUSED)
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get status entity) STATUS-VERIFIED) ERR-VERIFICATION-REQUIRED)
    
    ;; Update permissions
    (map-set civic-entities
      { entity-id: entity-id }
      (merge entity { permissions: new-permissions })
    )
    
    ;; Log the permission update
    (log-admin-action u5 entity-id "Permissions updated" none)
    
    (ok true)
  )
)

;; Suspend an entity
(define-public (suspend-entity (entity-id uint) (reason (string-ascii 256)))
  (let (
    (entity (unwrap! (map-get? civic-entities { entity-id: entity-id }) ERR-ENTITY-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    
    ;; Update status to suspended
    (map-set civic-entities
      { entity-id: entity-id }
      (merge entity { status: STATUS-SUSPENDED })
    )
    
    ;; Log the suspension
    (log-admin-action u6 entity-id reason none)
    
    (ok true)
  )
)

;; Update entity activity (called by governance records contract)
(define-public (update-entity-activity (entity-id uint) (activity-type uint))
  (let (
    (entity (unwrap! (map-get? civic-entities { entity-id: entity-id }) ERR-ENTITY-NOT-FOUND))
  )
    (asserts! (var-get registry-active) ERR-REGISTRY-PAUSED)
    (asserts! (>= (get status entity) STATUS-VERIFIED) ERR-VERIFICATION-REQUIRED)
    
    ;; Update last activity
    (map-set civic-entities
      { entity-id: entity-id }
      (merge entity { last-activity: stacks-block-height })
    )
    
    ;; Update metrics
    (update-entity-metrics entity-id activity-type u1)
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get entity information
(define-read-only (get-entity (entity-id uint))
  (map-get? civic-entities { entity-id: entity-id })
)

;; Get entity member information
(define-read-only (get-entity-member (entity-id uint) (member principal))
  (map-get? entity-members { entity-id: entity-id, member: member })
)

;; Get entity metrics
(define-read-only (get-entity-metrics (entity-id uint))
  (map-get? entity-metrics { entity-id: entity-id })
)

;; Get verification request
(define-read-only (get-verification-request (entity-id uint))
  (map-get? verification-requests { entity-id: entity-id })
)

;; Check if principal has permission for entity
(define-read-only (has-entity-permission (entity-id uint) (member principal) (permission uint))
  (is-authorized-member entity-id member permission)
)

;; Get jurisdiction information
(define-read-only (get-jurisdiction (jurisdiction-code (string-ascii 128)))
  (map-get? jurisdictions { jurisdiction-code: jurisdiction-code })
)

;; Get entity relationship
(define-read-only (get-entity-relationship (parent-entity uint) (child-entity uint))
  (map-get? entity-relationships { parent-entity: parent-entity, child-entity: child-entity })
)

;; Get admin action
(define-read-only (get-admin-action (action-id uint))
  (map-get? admin-actions { action-id: action-id })
)

;; Get total entities count
(define-read-only (get-total-entities)
  (var-get total-entities)
)

;; Get verified entities count
(define-read-only (get-verified-entities-count)
  (var-get verified-entities)
)

;; Get next entity ID
(define-read-only (get-next-entity-id)
  (var-get next-entity-id)
)

;; Check if registry is active
(define-read-only (is-registry-active)
  (var-get registry-active)
)

;; Get contract admin
(define-read-only (get-contract-admin)
  CONTRACT-ADMIN
)

