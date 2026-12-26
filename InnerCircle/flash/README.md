# Ring light, screen flash, and a photobooth that turns around

`node patch.js public` runs after `admin-unlimited/patch.js` and turns `base.sha256` into `new.sha256`.
- Front camera with the flash on: the camera's face turns white while framing, then the whole screen goes white for 0.45s before the shot.
- The photobooth always has the ring light on the front camera. On the back camera it uses the phone's own light where the browser allows it.
