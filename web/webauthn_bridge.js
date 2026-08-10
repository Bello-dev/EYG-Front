/**
 * MentorHer WebAuthn bridge for admin passkey unlock.
 * Converts between JSON (base64url) and browser ArrayBuffer APIs.
 */
(function () {
  function b64urlToBuf(value) {
    const padded = String(value).replace(/-/g, '+').replace(/_/g, '/');
    const pad = '='.repeat((4 - (padded.length % 4)) % 4);
    const binary = atob(padded + pad);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i += 1) {
      bytes[i] = binary.charCodeAt(i);
    }
    return bytes.buffer;
  }

  function bufToB64url(buffer) {
    const bytes = new Uint8Array(buffer);
    let binary = '';
    for (let i = 0; i < bytes.length; i += 1) {
      binary += String.fromCharCode(bytes[i]);
    }
    return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
  }

  function prepareCreateOptions(options) {
    const publicKey = Object.assign({}, options);
    publicKey.challenge = b64urlToBuf(options.challenge);
    publicKey.user = Object.assign({}, options.user, {
      id: b64urlToBuf(options.user.id),
    });
    if (Array.isArray(options.excludeCredentials)) {
      publicKey.excludeCredentials = options.excludeCredentials.map(function (cred) {
        return Object.assign({}, cred, { id: b64urlToBuf(cred.id) });
      });
    }
    return publicKey;
  }

  function prepareGetOptions(options) {
    const publicKey = Object.assign({}, options);
    publicKey.challenge = b64urlToBuf(options.challenge);
    if (Array.isArray(options.allowCredentials)) {
      publicKey.allowCredentials = options.allowCredentials.map(function (cred) {
        return Object.assign({}, cred, { id: b64urlToBuf(cred.id) });
      });
    }
    return publicKey;
  }

  function serializeCredential(cred) {
    const response = cred.response;
    const out = {
      id: cred.id,
      rawId: bufToB64url(cred.rawId),
      type: cred.type,
      clientExtensionResults: cred.getClientExtensionResults
        ? cred.getClientExtensionResults()
        : {},
      response: {},
    };
    if (cred.authenticatorAttachment) {
      out.authenticatorAttachment = cred.authenticatorAttachment;
    }
    if (response.attestationObject) {
      out.response = {
        clientDataJSON: bufToB64url(response.clientDataJSON),
        attestationObject: bufToB64url(response.attestationObject),
        transports:
          typeof response.getTransports === 'function' ? response.getTransports() : [],
      };
    } else {
      out.response = {
        clientDataJSON: bufToB64url(response.clientDataJSON),
        authenticatorData: bufToB64url(response.authenticatorData),
        signature: bufToB64url(response.signature),
        userHandle: response.userHandle ? bufToB64url(response.userHandle) : null,
      };
    }
    return out;
  }

  window.mentorHerWebAuthn = {
    isSupported: function () {
      return !!(window.PublicKeyCredential && navigator.credentials);
    },
    create: async function (options) {
      const cred = await navigator.credentials.create({
        publicKey: prepareCreateOptions(options),
      });
      if (!cred) {
        throw new Error('Passkey registration cancelled');
      }
      return serializeCredential(cred);
    },
    get: async function (options) {
      const cred = await navigator.credentials.get({
        publicKey: prepareGetOptions(options),
      });
      if (!cred) {
        throw new Error('Passkey authentication cancelled');
      }
      return serializeCredential(cred);
    },
  };
})();
