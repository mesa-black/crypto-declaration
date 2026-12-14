---
title: "A Well-Known Location for Signed Declarations of Cryptographic Lifetimes"
abbrev: "Crypto Declaration"
docname: draft-nadaud-crypto-declaration-00
category: info
ipr: trust200902
submissiontype: IETF
area: ""
workgroup: ""
keyword:
 - well-known URI
 - post-quantum
 - cryptographic inventory
 - data lifetime
 - DNSSEC
stand_alone: yes
pi: [toc, sortrefs, symrefs]

author:
 -
    fullname: Jérôme Nadaud
    organization: BlackMesa
    city: Paris
    country: France
    email: hello@mesa.black

normative:
  RFC2119:
  RFC8174:
  RFC3339:
  RFC4648:
  RFC4033:
  RFC4035:
  RFC7493:
  RFC8032:
  RFC8259:
  RFC8552:
  RFC8615:
  RFC8785:
  FIPS204:
    title: "Module-Lattice-Based Digital Signature Standard"
    author:
      org: National Institute of Standards and Technology
    date: 2024-08
    seriesinfo:
      FIPS: "204"
      DOI: 10.6028/NIST.FIPS.204

informative:
  RFC3161:
  RFC9116:
  NISTIR8547:
    title: "Transition to Post-Quantum Cryptography Standards"
    author:
      org: National Institute of Standards and Technology
    date: 2024-11
    seriesinfo:
      NIST IR: "8547 (Initial Public Draft)"
  OPENTIMESTAMPS:
    title: "OpenTimestamps: a timestamping proof standard"
    target: https://opentimestamps.org/
    author:
      org: OpenTimestamps
    date: false
  SABLIER:
    title: "Sablier: a cryptographic inventory dated against the quantum risk"
    target: https://github.com/mesa-black/sablier
    author:
      org: BlackMesa
    date: 2026

--- abstract

This document defines a JSON document, published at a well-known URI, in
which the operator of a site declares how long the data it protects must
remain confidential, which deadlines for retiring classical cryptography it
works to, and which keys sign the reports it publishes about its own
cryptography. The declaration is signed twice, with Ed25519 and with ML-DSA-65,
over a canonical form of the whole document, and the signing keys are bound to
the domain by a DNSSEC-signed record. A reader can thus learn, without trusting
the web server alone, what a site had committed to and since when.

--- middle

# Introduction

A site can say at a well-known location whom to contact about a
vulnerability {{RFC9116}}. It has no location at which to say what it
protects, for how long, and with what.

That question became pressing with the prospect of cryptographically
relevant quantum computers. Traffic recorded today can be decrypted the day
the key exchange that protected it is broken ("harvest now, decrypt later").
Whether that matters for a given piece of data depends on a number no probe
can measure from outside: how many years the data must stay confidential. A
password-reset link matters for minutes; a medical record for decades. The
deadlines against which that number is compared, such as those published in
{{NISTIR8547}}, are likewise a choice the operator makes and should be able to
state.

What a site negotiates (its TLS versions, key exchange groups, certificates)
is visible to anybody who connects. What it intends is not. This document
defines a place and a format for the latter: a declaration of data lifetimes
and deadlines, signed by the operator, bound to the domain by DNSSEC, and
optionally dated by third parties. Tools that inventory a system's
cryptography can then compare what they find against what was declared, and
anybody can later ask "what had you promised, and when?".

The format is derived from the declaration file of the Sablier tool
{{SABLIER}}, whose earlier, unversioned form was published at
`/.well-known/sablier.json`. Writing this specification found weaknesses in
that form (see {{prior}}); the format defined here does not share them.

## Requirements Language

{::boilerplate bcp14-tagged}

## Terminology

Declaration:
: The JSON document defined in {{document}}.

Endorsement:
: The detached signature over a declaration, defined in {{endorsement}}.

Key set:
: The pair of public keys, one Ed25519 and one ML-DSA-65, that sign a
  declaration and the reports the operator publishes.

Lifetime:
: The number of years during which a category of data must remain
  confidential, counted from the time it is produced.

# Locations {#locations}

A declaration for the host `example.com` is retrieved with an HTTPS GET
request to:

~~~
https://example.com/.well-known/crypto-declaration.json
~~~

Its endorsement is retrieved from:

~~~
https://example.com/.well-known/crypto-declaration.json.sig
~~~

Both resources MUST be served over HTTPS. The declaration MUST be served with
the media type `application/json`. A declaration applies to the host it is
retrieved from; it does not apply to other hosts, including subdomains, unless
they serve it themselves.

The key set that signs the declaration is bound to the host by a TXT record
at the underscored name `_crypto-declaration` under that host
({{binding}}).

# The Declaration {#document}

A declaration is a JSON object {{RFC8259}} that MUST also be an I-JSON
message {{RFC7493}}: UTF-8, no duplicate member names, and numbers that are
integers within the range I-JSON allows. Members not defined here MUST be
ignored by processors, but are covered by the endorsement like any other
member (see {{canonical}}). Member names beginning with an underscore (`_`)
are reserved for human-readable comments.

## Members

version:
: REQUIRED. The integer `1`. A processor MUST reject a declaration whose
  version it does not implement.

host:
: REQUIRED. The host name the declaration applies to, in lowercase. A
  processor MUST reject a declaration whose `host` differs from the host it
  was retrieved from.

declared_by:
: REQUIRED. A string naming the person or organisation answerable for the
  declaration.

declared_on:
: REQUIRED. A full-date as defined in {{RFC3339}}: the day the decisions it
  records were taken.

deadlines:
: REQUIRED. An object with two integer members, `deprecation` and
  `disallowance`: the years after which the operator treats classical
  public-key cryptography (RSA, finite-field and elliptic-curve
  Diffie-Hellman and signatures) as deprecated and as disallowed. A string
  member `source` MAY name the publication the years are taken from, such as
  "NIST IR 8547".

default_lifetime_years:
: REQUIRED. A non-negative integer: the lifetime of data not covered by any
  entry of `data`.

service_until:
: OPTIONAL. An integer year after which the service will no longer produce
  new data. Absent means not declared.

data:
: REQUIRED. An array of objects, each describing a category of data
  ({{data}}). The array MAY be empty. Order is significant: where a processor
  maps something to a category by matching `scope`, the first matching entry
  applies.

keys:
: REQUIRED. An object with two string members, `ed25519` and `ml-dsa-65`:
  the key set. `ed25519` is the base64 encoding ({{RFC4648}}, Section 4,
  with padding) of the 32-byte public key {{RFC8032}}. `ml-dsa-65` is the
  base64 encoding of the 1952-byte ML-DSA-65 public key {{FIPS204}}.

## Data Categories {#data}

Each entry of `data` is an object with the following members.

name:
: REQUIRED. A string naming the category, unique within the declaration.

lifetime_years:
: REQUIRED. A non-negative integer: how many years data of this category must
  remain confidential.

trust_anchor:
: OPTIONAL. A boolean, default `false`. `true` when the category holds keys
  or roots of trust whose compromise would let an attacker impersonate the
  operator after the fact, which makes their deadline the deprecation year
  rather than the disallowance year.

hybrid_required:
: OPTIONAL. A boolean, default `false`. `true` when the operator requires
  that data of this category be protected by a hybrid (classical and
  post-quantum) mechanism.

scope:
: OPTIONAL. An array of strings identifying where data of this category
  lives, such as paths or service names. Their syntax is defined by the tool
  that produces the declaration; this document gives them no meaning beyond
  equality.

note:
: OPTIONAL. A string explaining the decision to a human reader.

A processor that evaluates cryptography protecting data of a category
compares the year the data was produced plus `lifetime_years` with the
applicable deadline: the deprecation year when `trust_anchor` is `true`, the
disallowance year otherwise. Data whose confidentiality must outlast the
deadline is at risk from classical key exchange today.

# The Endorsement {#endorsement}

## Canonical Form {#canonical}

The bytes signed are derived from the JSON Canonicalization Scheme
{{RFC8785}} (JCS) of the whole declaration. JCS fixes member order,
whitespace and number and string encoding, so reformatting a declaration or
reordering its members does not change them, while changing any value,
including comments, does. Array order is preserved, since it is significant
({{data}}).

Let D be the JCS serialisation of the declaration, and T the value of
`signed_at` in the endorsement, as US-ASCII. The message M is:

~~~
M = "crypto-declaration/1" || 0x0A || T || 0x0A || SHA-256(D)
~~~

where `||` is concatenation, `0x0A` a single line feed and SHA-256(D) the 32
raw bytes of the digest.

## Format

The endorsement is a JSON object, served at the location given in
{{locations}}, with the following members.

version:
: REQUIRED. The integer `1`.

signed_at:
: REQUIRED. A date-time as defined in {{RFC3339}}, in UTC with the `Z`
  suffix, at which the operator signed.

digest:
: REQUIRED. The lowercase hexadecimal SHA-256 of D, as a convenience for
  readers. A verifier MUST recompute it and MUST NOT rely on this member.

signatures:
: REQUIRED. An object with two members:

  - `ed25519`: the base64 encoding of the 64-byte Ed25519 signature
    {{RFC8032}} of M, with the private key matching `keys.ed25519`;
  - `ml-dsa-65`: the base64 encoding of the ML-DSA-65 signature {{FIPS204}}
    of M, with the private key matching `keys.ml-dsa-65`, using the pure
    (not pre-hashed) variant and the context string "crypto-declaration/1".

timestamps:
: OPTIONAL. An array of base64-encoded time-stamp tokens {{RFC3161}} whose
  message imprint is SHA-256(M). They let a reader establish that the
  endorsement existed no later than the time a third party attests,
  independently of `signed_at`, which the operator asserts. Other proofs of
  existence, such as an {{OPENTIMESTAMPS}} proof of SHA-256(M), MAY be
  published beside the endorsement; this document does not define their
  location.

Both signatures are REQUIRED. The two algorithms are combined so that the
endorsement remains unforgeable as long as either holds: Ed25519 against an
attacker without a cryptographically relevant quantum computer, ML-DSA-65
against one with it.

# Binding the Keys to the Domain {#binding}

Whoever can change the files served by a web server can change the
declaration, the endorsement and the keys named in both at once. Signatures
alone cannot detect that. The key set is therefore also published in the DNS,
under the control of whoever controls the domain, and protected by DNSSEC
{{RFC4033}} {{RFC4035}}.

The key fingerprint F is the lowercase hexadecimal SHA-256 of the JCS
serialisation of the `keys` object of the declaration. The operator publishes
a TXT record at `_crypto-declaration.<host>` whose single character-string
is:

~~~
v=cd1; fp=<F>
~~~

More than one such record MAY be published during a key rollover; a key set
is bound if its fingerprint appears in any of them.

# Verification {#verification}

A verifier proceeds as follows and reports exactly one of the outcomes in
{{outcomes}}.

1. Retrieve the declaration and the endorsement from the host over HTTPS,
   validating the server certificate.
2. Parse the declaration as I-JSON. Reject it if `version` is not 1, if
   `host` differs from the host it was retrieved from, or if a REQUIRED
   member is missing or of the wrong type.
3. Parse the endorsement. Reject it if `version` is not 1 or a REQUIRED
   member is missing.
4. Compute D, then M from D and `signed_at`.
5. Verify `signatures.ed25519` over M with `keys.ed25519`. If it does not
   verify, the endorsement is invalid.
6. Verify `signatures.ml-dsa-65` over M with `keys.ml-dsa-65`. If it does not
   verify, the endorsement is invalid. A verifier that does not implement
   ML-DSA-65 MUST NOT report the endorsement as valid; it reports it as
   unverified.
7. Query the TXT records at `_crypto-declaration.<host>` with DNSSEC
   validation, and compute F. If a validated record carries F, the key set
   is bound. If the records are validated and none carries F, the
   endorsement is invalid for this host. If the answer cannot be validated
   (no DNSSEC, or a validation failure), the key set is unbound.
8. If `timestamps` is present, verify each token's signature and message
   imprint; report the earliest attested time.

## Outcomes {#outcomes}

valid:
: Both signatures verify and the key set is bound by a DNSSEC-validated
  record.

valid, unbound:
: Both signatures verify, but the binding could not be validated. The
  declaration is consistent, and says nothing about who controls the domain.

unverified:
: The verifier could not check one of the signatures, for want of an
  implementation. It MUST NOT be reported as valid.

invalid:
: A signature does not verify, a required member is missing, or a validated
  DNS record names other keys.

A verifier MAY additionally compare F with a fingerprint obtained through
another channel, for instance from the operator in person.

# Example

A declaration:

~~~ json
{
  "version": 1,
  "host": "example.com",
  "declared_by": "Example Operations",
  "declared_on": "2026-12-15",
  "deadlines": {
    "deprecation": 2030,
    "disallowance": 2035,
    "source": "NIST IR 8547"
  },
  "default_lifetime_years": 3,
  "service_until": 2040,
  "data": [
    {
      "name": "customer records",
      "lifetime_years": 10,
      "hybrid_required": true,
      "scope": ["db/customers"],
      "note": "Kept ten years after the end of the contract."
    },
    {
      "name": "signing keys",
      "lifetime_years": 0,
      "trust_anchor": true,
      "scope": ["keys/*"]
    }
  ],
  "keys": {
    "ed25519": "Ag/9d1zbK2IzxSWLEu80SLFuEhYy04wSUFGxaSwz6pI=",
    "ml-dsa-65": "MIIHsjALBglghkgBZQMEAxIDggehAORJ...(1952 bytes)"
  }
}
~~~

Its endorsement (signatures shortened):

~~~ json
{
  "version": 1,
  "signed_at": "2026-12-15T09:30:00Z",
  "digest": "<lowercase hex SHA-256 of D>",
  "signatures": {
    "ed25519": "fT0n...==",
    "ml-dsa-65": "q3Rk...=="
  }
}
~~~

The DNS record that binds its keys:

~~~ dns
_crypto-declaration.example.com. 3600 IN TXT
    "v=cd1; fp=<lowercase hex SHA-256 of JCS(keys)>"
~~~

# Security Considerations

## What a signature proves

A valid endorsement proves that whoever holds the key set signed the
declaration, and, with time-stamp tokens, that it existed no later than a
given time. It does not prove that the declaration is true, nor that the
site behaves as declared. Declarations are statements of intent, to be
compared with what can be measured.

## Key binding {#keybinding}

Without the DNS binding, an attacker who can write to the web server can
replace the declaration, the endorsement and the keys together, and every
signature will verify. The outcome "valid, unbound" exists so that this case
is never reported as plain "valid". Operators SHOULD sign their zone with
DNSSEC and publish the record; verifiers SHOULD validate it.

## Downgrade

Both signatures are required, and a verifier unable to check one reports the
endorsement as unverified, never as valid. An attacker cannot therefore strip
the post-quantum signature to fall back to Ed25519 alone, nor the reverse.

## Replay and rollback

An attacker able to serve files on the host can serve an older declaration
with its older, valid endorsement. `signed_at` and time-stamp tokens let a
verifier that has seen a later endorsement detect the rollback; a verifier
seeing a declaration for the first time cannot. Operators that rotate keys
SHOULD remove the fingerprint of retired key sets from the DNS, which makes
endorsements by those keys invalid.

## Canonicalisation

The signed bytes are derived from JCS {{RFC8785}}, which has a single
canonical form for every I-JSON value. Implementations MUST NOT sign or
verify a serialisation of their own.

## Disclosure

A declaration discloses which categories of data a site holds and for how
long it keeps them, and `scope` may disclose internal paths or service
names. Operators SHOULD publish only what they would state publicly, and MAY
omit `scope`.

# Privacy Considerations

A declaration contains no personal data about visitors. `declared_by` names
whoever answers for it, which may be a person; operators MAY name a role or
an organisation instead.

# IANA Considerations

## Well-Known URI

IANA is asked to register the following in the "Well-Known URIs" registry
established by {{RFC8615}}:

URI suffix:
: crypto-declaration.json

Change controller:
: Jérôme Nadaud (hello@mesa.black)

Specification document:
: This document

Status:
: provisional

Related information:
: The endorsement is served at the same location with the suffix `.sig`
  appended.

## Underscored DNS Node Name

IANA is asked to register the following in the "Underscored and Globally
Scoped DNS Node Names" registry established by {{RFC8552}}:

RR Type:
: TXT

_NODE NAME:
: _crypto-declaration

Reference:
: This document

--- back

# The Earlier Form {#prior}
{:numbered="false"}

The Sablier tool {{SABLIER}} published an unversioned declaration at
`/.well-known/sablier.json`. Specifying it exactly showed that its endorsement
was checked against the key written in the signature file rather than
against keys the declaration names, that its digest covered only part of the
document and joined fields without escaping, and that its post-quantum
signature could be removed without the result changing. Sablier 0.20.0 bound
endorsements to the declared keys and made the post-quantum signature
mandatory where a post-quantum key is declared. The format defined in this
document is signed in full through JCS, requires both signatures, binds the
keys through DNSSEC, and carries a version.

# Acknowledgments
{:numbered="false"}

This format was first published at `/.well-known/sablier.json` by the sites of
BlackMesa, which measures the post-quantum readiness of French organisations.
