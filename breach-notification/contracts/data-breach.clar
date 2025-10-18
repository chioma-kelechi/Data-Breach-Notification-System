;; Data Breach Notification System
;; A decentralized system for reporting and tracking data breaches

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-severity (err u105))
(define-constant err-already-resolved (err u106))

;; Data Variables
(define-data-var breach-counter uint u0)
(define-data-var organization-counter uint u0)

;; Data Maps
(define-map organizations
    { org-id: uint }
    {
        name: (string-ascii 100),
        admin: principal,
        registered-at: uint,
        active: bool
    }
)

(define-map organization-lookup
    { admin: principal }
    { org-id: uint }
)

(define-map breaches
    { breach-id: uint }
    {
        org-id: uint,
        reporter: principal,
        severity: (string-ascii 20),
        affected-users: uint,
        breach-date: uint,
        reported-at: uint,
        description: (string-utf8 500),
        status: (string-ascii 20),
        resolved-at: (optional uint)
    }
)

(define-map breach-updates
    { breach-id: uint, update-id: uint }
    {
        updater: principal,
        timestamp: uint,
        old-status: (string-ascii 20),
        new-status: (string-ascii 20),
        notes: (string-utf8 300)
    }
)

(define-map breach-update-counter
    { breach-id: uint }
    { count: uint }
)

(define-map authorized-auditors
    { auditor: principal }
    { authorized: bool, authorized-at: uint }
)

;; Private Functions
(define-private (is-valid-severity (severity (string-ascii 20)))
    (or 
        (is-eq severity "critical")
        (or (is-eq severity "high")
            (or (is-eq severity "medium")
                (is-eq severity "low"))))
)

(define-private (is-valid-status (status (string-ascii 20)))
    (or 
        (is-eq status "reported")
        (or (is-eq status "investigating")
            (or (is-eq status "mitigating")
                (or (is-eq status "resolved")
                    (is-eq status "closed")))))
)

;; Read-Only Functions
(define-read-only (get-organization (org-id uint))
    (map-get? organizations { org-id: org-id })
)

(define-read-only (get-organization-by-admin (admin principal))
    (match (map-get? organization-lookup { admin: admin })
        lookup (map-get? organizations { org-id: (get org-id lookup) })
        none
    )
)

(define-read-only (get-breach (breach-id uint))
    (map-get? breaches { breach-id: breach-id })
)

(define-read-only (get-breach-update (breach-id uint) (update-id uint))
    (map-get? breach-updates { breach-id: breach-id, update-id: update-id })
)

(define-read-only (get-breach-update-count (breach-id uint))
    (default-to u0 
        (get count (map-get? breach-update-counter { breach-id: breach-id }))
    )
)

(define-read-only (is-authorized-auditor (auditor principal))
    (default-to false
        (get authorized (map-get? authorized-auditors { auditor: auditor }))
    )
)

(define-read-only (get-total-breaches)
    (var-get breach-counter)
)

(define-read-only (get-total-organizations)
    (var-get organization-counter)
)

(define-read-only (is-organization-admin (org-id uint) (user principal))
    (match (map-get? organizations { org-id: org-id })
        org (is-eq (get admin org) user)
        false
    )
)

;; Public Functions - Organization Management
(define-public (register-organization (name (string-ascii 100)))
    (let
        (
            (new-org-id (+ (var-get organization-counter) u1))
        )
        (asserts! (is-none (map-get? organization-lookup { admin: tx-sender })) err-already-exists)
        
        (map-set organizations
            { org-id: new-org-id }
            {
                name: name,
                admin: tx-sender,
                registered-at: block-height,
                active: true
            }
        )
        
        (map-set organization-lookup
            { admin: tx-sender }
            { org-id: new-org-id }
        )
        
        (var-set organization-counter new-org-id)
        (ok new-org-id)
    )
)

(define-public (deactivate-organization (org-id uint))
    (let
        (
            (org (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
        )
        (asserts! (is-eq (get admin org) tx-sender) err-unauthorized)
        
        (map-set organizations
            { org-id: org-id }
            (merge org { active: false })
        )
        (ok true)
    )
)

;; Public Functions - Breach Reporting
(define-public (report-breach 
    (org-id uint)
    (severity (string-ascii 20))
    (affected-users uint)
    (breach-date uint)
    (description (string-utf8 500)))
    (let
        (
            (org (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
            (new-breach-id (+ (var-get breach-counter) u1))
        )
        (asserts! (get active org) err-unauthorized)
        (asserts! (is-eq (get admin org) tx-sender) err-unauthorized)
        (asserts! (is-valid-severity severity) err-invalid-severity)
        
        (map-set breaches
            { breach-id: new-breach-id }
            {
                org-id: org-id,
                reporter: tx-sender,
                severity: severity,
                affected-users: affected-users,
                breach-date: breach-date,
                reported-at: block-height,
                description: description,
                status: "reported",
                resolved-at: none
            }
        )
        
        (map-set breach-update-counter
            { breach-id: new-breach-id }
            { count: u0 }
        )
        
        (var-set breach-counter new-breach-id)
        (ok new-breach-id)
    )
)

;; Public Functions - Breach Status Management
(define-public (update-breach-status
    (breach-id uint)
    (new-status (string-ascii 20))
    (notes (string-utf8 300)))
    (let
        (
            (breach (unwrap! (map-get? breaches { breach-id: breach-id }) err-not-found))
            (org-id (get org-id breach))
            (old-status (get status breach))
            (update-count (get-breach-update-count breach-id))
            (new-update-id (+ update-count u1))
            (is-admin (is-organization-admin org-id tx-sender))
            (is-auditor (is-authorized-auditor tx-sender))
        )
        (asserts! (or is-admin is-auditor) err-unauthorized)
        (asserts! (is-valid-status new-status) err-invalid-status)
        (asserts! (not (is-eq old-status "closed")) err-already-resolved)
        
        (map-set breaches
            { breach-id: breach-id }
            (merge breach {
                status: new-status,
                resolved-at: (if (or (is-eq new-status "resolved") (is-eq new-status "closed"))
                    (some block-height)
                    (get resolved-at breach))
            })
        )
        
        (map-set breach-updates
            { breach-id: breach-id, update-id: new-update-id }
            {
                updater: tx-sender,
                timestamp: block-height,
                old-status: old-status,
                new-status: new-status,
                notes: notes
            }
        )
        
        (map-set breach-update-counter
            { breach-id: breach-id }
            { count: new-update-id }
        )
        
        (ok true)
    )
)

;; Public Functions - Auditor Management
(define-public (authorize-auditor (auditor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set authorized-auditors
            { auditor: auditor }
            { authorized: true, authorized-at: block-height }
        )
        (ok true)
    )
)

(define-public (revoke-auditor (auditor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set authorized-auditors
            { auditor: auditor }
            { authorized: false, authorized-at: block-height }
        )
        (ok true)
    )
)