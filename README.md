# A well-known location for signed declarations of cryptographic lifetimes

The source of the Internet-Draft `draft-nadaud-crypto-declaration`: a JSON
document at `/.well-known/crypto-declaration.json` in which a site declares
how long the data it protects must remain confidential and which deadlines for
retiring classical cryptography it works to, signed with Ed25519 and ML-DSA-65
over its canonical form (JCS), and bound to the domain by a DNSSEC-signed TXT
record at `_crypto-declaration.<host>`.

- **Published:** [draft-nadaud-crypto-declaration-00](https://datatracker.ietf.org/doc/draft-nadaud-crypto-declaration/) on the IETF datatracker, 2026-12-14
- [The draft as text](draft-nadaud-crypto-declaration.txt), [as HTML](draft-nadaud-crypto-declaration.html)
- The source: [draft-nadaud-crypto-declaration.md](draft-nadaud-crypto-declaration.md) (kramdown-rfc)

`make` rebuilds the XML, text and HTML with the IETF's own tools, in
containers.

This format succeeds the unversioned `/.well-known/sablier.json` of
[Sablier](https://github.com/mesa-black/sablier); Appendix "The Earlier Form"
says why it differs.

Comments: issues on this repository, or hello@mesa.black.
