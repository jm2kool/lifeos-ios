# Admins shoot without limits

`node patch.js public` turns the live files (`base.sha256`, which includes the plus and ratings releases) into `new.sha256`.
An admin's photo or strip is numbered by the clock rather than by a slot, so it is never counted and never clashes. Guests are unchanged.
`rules.js` makes the matching change to the Firestore rules. Publish the rules before the site.
