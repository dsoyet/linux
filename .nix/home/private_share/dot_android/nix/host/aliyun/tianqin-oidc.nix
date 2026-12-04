{ config, pkgs, ... }:
let
  auth = config.services.authelia.instances.main;
  state = "/var/lib/authelia-main";
  initialize = pkgs.writeText "initialize-tianqin-oidc.py" ''
    import json, os, pathlib, pwd, secrets, subprocess, tempfile
    state = pathlib.Path("${state}")
    account = pwd.getpwnam("${auth.user}")
    def save_new(name, value):
        path = state / name
        if path.exists(): return
        fd, tmp = tempfile.mkstemp(dir=state, prefix=".oidc-")
        try:
            os.fchmod(fd, 0o600)
            os.fchown(fd, account.pw_uid, account.pw_gid)
            with os.fdopen(fd, "w") as stream:
                stream.write(value)
                stream.flush()
                os.fsync(stream.fileno())
            os.link(tmp, path)
        finally:
            os.unlink(tmp)
    save_new("tianqin-oidc-hmac", secrets.token_hex(64))
    if not (state / "tianqin-oidc-rsa.pem").exists():
        key = subprocess.run(["${pkgs.openssl}/bin/openssl", "genpkey", "-algorithm", "RSA", "-pkeyopt", "rsa_keygen_bits:3072"], check=True, capture_output=True, text=True).stdout
        save_new("tianqin-oidc-rsa.pem", key)
  '';
in {
  services.authelia.instances.main = {
    secrets.oidcHmacSecretFile = "${state}/tianqin-oidc-hmac";
    secrets.oidcIssuerPrivateKeyFile = "${state}/tianqin-oidc-rsa.pem";
    settings.identity_providers.oidc = {
      enforce_pkce = "always";
      scopes."tianqin:read".claims = [ "preferred_username" ];
      authorization_policies.tianqin-owner = {
        default_policy = "deny";
        rules = [{ policy = "one_factor"; subject = "user:share"; }];
      };
      clients = [{
        client_id = "tianqin-chatgpt";
        client_name = "Private Tianqin MCP (ChatGPT)";
        public = true;
        authorization_policy = "tianqin-owner";
        require_pkce = true;
        pkce_challenge_method = "S256";
        token_endpoint_auth_method = "none";
        redirect_uris = [
          "https://chatgpt.com/connector_platform_oauth_redirect"
          "https://chatgpt.com/aip/plugin/oauth/callback"
        ];
        audience = [ "https://dsoleaf.top/mcp/tianqin" ];
        requested_audience_mode = "implicit";
        scopes = [ "openid" "profile" "email" "offline_access" "tianqin:read" ];
        grant_types = [ "authorization_code" "refresh_token" ];
        response_types = [ "code" ];
        access_token_signed_response_alg = "RS256";
      }];
    };
  };
  system.activationScripts.tianqinOidc = {
    deps = [ "dsoleafAuthelia" ];
    text = ''${pkgs.python3}/bin/python3 ${initialize}'';
  };
}
