;; title: documentary-rights
;; version: 1.0.0
;; summary: IP registry smart contract for documentary film rights and subject matter licensing
;; description: This contract manages the registration of documentary projects,
;;              licensing of subject matter rights, and tracking of rights ownership.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-LICENSE (err u103))
(define-constant ERR-LICENSE-EXPIRED (err u104))
(define-constant ERR-INVALID-PARAMETERS (err u105))
(define-constant ERR-RIGHTS-ALREADY-GRANTED (err u106))
(define-constant ERR-RIGHTS-NOT-GRANTED (err u107))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; data vars
;;

;; Global counters for unique IDs
(define-data-var documentary-id-nonce uint u0)
(define-data-var subject-matter-id-nonce uint u0)
(define-data-var license-id-nonce uint u0)

;; data maps
;;

;; Documentary project registry
(define-map documentaries
  { documentary-id: uint }
  {
    title: (string-ascii 256),
    producer: principal,
    registered-at: uint,
    description: (string-utf8 1024),
    active: bool
  }
)

;; Subject matter registry (people, events, locations featured in documentaries)
(define-map subject-matters
  { subject-id: uint }
  {
    name: (string-utf8 256),
    subject-type: (string-ascii 64), ;; "person", "event", "location", "organization"
    rights-holder: principal,
    registered-at: uint,
    description: (string-utf8 1024),
    active: bool
  }
)

;; License registry connecting documentaries to subject matters
(define-map licenses
  { license-id: uint }
  {
    documentary-id: uint,
    subject-id: uint,
    licensee: principal, ;; documentary producer
    licensor: principal, ;; subject matter rights holder
    granted-at: uint,
    expires-at: uint,
    license-type: (string-ascii 64), ;; "exclusive", "non-exclusive", "perpetual"
    terms: (string-utf8 512),
    active: bool
  }
)

;; Track which documentaries have licenses for which subjects
(define-map documentary-subject-licenses
  { documentary-id: uint, subject-id: uint }
  { license-id: uint }
)

;; Reverse lookup: principal to their documentaries
(define-map producer-documentaries
  { producer: principal, documentary-id: uint }
  { exists: bool }
)

;; Reverse lookup: principal to their subject matters
(define-map rights-holder-subjects
  { rights-holder: principal, subject-id: uint }
  { exists: bool }
)

;; public functions
;;

;; Register a new documentary project
(define-public (register-documentary (title (string-ascii 256)) (description (string-utf8 1024)))
  (let
    (
      (new-id (+ (var-get documentary-id-nonce) u1))
    )
    ;; Validate parameters
    (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)

    ;; Store documentary details
    (map-set documentaries
      { documentary-id: new-id }
      {
        title: title,
        producer: tx-sender,
        registered-at: block-height,
        description: description,
        active: true
      }
    )

    ;; Track producer's documentaries
    (map-set producer-documentaries
      { producer: tx-sender, documentary-id: new-id }
      { exists: true }
    )

    ;; Increment counter
    (var-set documentary-id-nonce new-id)

    (ok new-id)
  )
)

;; Register subject matter rights
(define-public (register-subject-matter
  (name (string-utf8 256))
  (subject-type (string-ascii 64))
  (description (string-utf8 1024)))
  (let
    (
      (new-id (+ (var-get subject-matter-id-nonce) u1))
    )
    ;; Validate parameters
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len subject-type) u0) ERR-INVALID-PARAMETERS)

    ;; Store subject matter details
    (map-set subject-matters
      { subject-id: new-id }
      {
        name: name,
        subject-type: subject-type,
        rights-holder: tx-sender,
        registered-at: block-height,
        description: description,
        active: true
      }
    )

    ;; Track rights holder's subjects
    (map-set rights-holder-subjects
      { rights-holder: tx-sender, subject-id: new-id }
      { exists: true }
    )

    ;; Increment counter
    (var-set subject-matter-id-nonce new-id)

    (ok new-id)
  )
)

;; Grant a license for a documentary to use subject matter
(define-public (grant-license
  (documentary-id uint)
  (subject-id uint)
  (licensee principal)
  (expires-at uint)
  (license-type (string-ascii 64))
  (terms (string-utf8 512)))
  (let
    (
      (subject-matter (unwrap! (map-get? subject-matters { subject-id: subject-id }) ERR-NOT-FOUND))
      (documentary (unwrap! (map-get? documentaries { documentary-id: documentary-id }) ERR-NOT-FOUND))
      (new-license-id (+ (var-get license-id-nonce) u1))
    )
    ;; Verify tx-sender is the rights holder
    (asserts! (is-eq tx-sender (get rights-holder subject-matter)) ERR-NOT-AUTHORIZED)

    ;; Verify documentary is active
    (asserts! (get active documentary) ERR-INVALID-LICENSE)

    ;; Verify subject matter is active
    (asserts! (get active subject-matter) ERR-INVALID-LICENSE)

    ;; Verify license doesn't already exist for this combination
    (asserts! (is-none (map-get? documentary-subject-licenses
      { documentary-id: documentary-id, subject-id: subject-id }))
      ERR-RIGHTS-ALREADY-GRANTED)

    ;; Verify expires-at is in the future (or u0 for perpetual)
    (asserts! (or (is-eq expires-at u0) (> expires-at block-height)) ERR-INVALID-PARAMETERS)

    ;; Create the license
    (map-set licenses
      { license-id: new-license-id }
      {
        documentary-id: documentary-id,
        subject-id: subject-id,
        licensee: licensee,
        licensor: tx-sender,
        granted-at: block-height,
        expires-at: expires-at,
        license-type: license-type,
        terms: terms,
        active: true
      }
    )

    ;; Link documentary to subject matter
    (map-set documentary-subject-licenses
      { documentary-id: documentary-id, subject-id: subject-id }
      { license-id: new-license-id }
    )

    ;; Increment counter
    (var-set license-id-nonce new-license-id)

    (ok new-license-id)
  )
)

;; Revoke a license
(define-public (revoke-license (license-id uint))
  (let
    (
      (license (unwrap! (map-get? licenses { license-id: license-id }) ERR-NOT-FOUND))
    )
    ;; Verify tx-sender is the licensor
    (asserts! (is-eq tx-sender (get licensor license)) ERR-NOT-AUTHORIZED)

    ;; Deactivate the license
    (map-set licenses
      { license-id: license-id }
      (merge license { active: false })
    )

    (ok true)
  )
)

;; Update documentary status
(define-public (update-documentary-status (documentary-id uint) (active bool))
  (let
    (
      (documentary (unwrap! (map-get? documentaries { documentary-id: documentary-id }) ERR-NOT-FOUND))
    )
    ;; Verify tx-sender is the producer
    (asserts! (is-eq tx-sender (get producer documentary)) ERR-NOT-AUTHORIZED)

    ;; Update status
    (map-set documentaries
      { documentary-id: documentary-id }
      (merge documentary { active: active })
    )

    (ok true)
  )
)

;; Update subject matter status
(define-public (update-subject-matter-status (subject-id uint) (active bool))
  (let
    (
      (subject-matter (unwrap! (map-get? subject-matters { subject-id: subject-id }) ERR-NOT-FOUND))
    )
    ;; Verify tx-sender is the rights holder
    (asserts! (is-eq tx-sender (get rights-holder subject-matter)) ERR-NOT-AUTHORIZED)

    ;; Update status
    (map-set subject-matters
      { subject-id: subject-id }
      (merge subject-matter { active: active })
    )

    (ok true)
  )
)

;; Transfer subject matter rights
(define-public (transfer-subject-rights (subject-id uint) (new-rights-holder principal))
  (let
    (
      (subject-matter (unwrap! (map-get? subject-matters { subject-id: subject-id }) ERR-NOT-FOUND))
    )
    ;; Verify tx-sender is the current rights holder
    (asserts! (is-eq tx-sender (get rights-holder subject-matter)) ERR-NOT-AUTHORIZED)

    ;; Remove from old rights holder's tracking
    (map-delete rights-holder-subjects
      { rights-holder: tx-sender, subject-id: subject-id }
    )

    ;; Add to new rights holder's tracking
    (map-set rights-holder-subjects
      { rights-holder: new-rights-holder, subject-id: subject-id }
      { exists: true }
    )

    ;; Transfer rights
    (map-set subject-matters
      { subject-id: subject-id }
      (merge subject-matter { rights-holder: new-rights-holder })
    )

    (ok true)
  )
)

;; read only functions
;;

;; Get documentary details
(define-read-only (get-documentary (documentary-id uint))
  (ok (map-get? documentaries { documentary-id: documentary-id }))
)

;; Get subject matter details
(define-read-only (get-subject-matter (subject-id uint))
  (ok (map-get? subject-matters { subject-id: subject-id }))
)

;; Get license details
(define-read-only (get-license (license-id uint))
  (ok (map-get? licenses { license-id: license-id }))
)

;; Check if a documentary has a license for a subject matter
(define-read-only (get-documentary-subject-license (documentary-id uint) (subject-id uint))
  (ok (map-get? documentary-subject-licenses { documentary-id: documentary-id, subject-id: subject-id }))
)

;; Verify if a license is valid (exists, active, and not expired)
(define-read-only (is-license-valid (license-id uint))
  (match (map-get? licenses { license-id: license-id })
    license (ok (and
      (get active license)
      (or
        (is-eq (get expires-at license) u0) ;; perpetual license
        (> (get expires-at license) block-height) ;; not expired
      )
    ))
    (ok false)
  )
)

;; Check if producer owns a documentary
(define-read-only (is-producer (producer principal) (documentary-id uint))
  (match (map-get? documentaries { documentary-id: documentary-id })
    documentary (ok (is-eq producer (get producer documentary)))
    (ok false)
  )
)

;; Check if principal is rights holder for subject matter
(define-read-only (is-rights-holder (rights-holder principal) (subject-id uint))
  (match (map-get? subject-matters { subject-id: subject-id })
    subject-matter (ok (is-eq rights-holder (get rights-holder subject-matter)))
    (ok false)
  )
)

;; Get current documentary ID counter
(define-read-only (get-documentary-count)
  (ok (var-get documentary-id-nonce))
)

;; Get current subject matter ID counter
(define-read-only (get-subject-matter-count)
  (ok (var-get subject-matter-id-nonce))
)

;; Get current license ID counter
(define-read-only (get-license-count)
  (ok (var-get license-id-nonce))
)

;; private functions
;;
