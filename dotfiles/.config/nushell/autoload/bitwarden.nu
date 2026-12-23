def --env tokens [] {
    $env.GITLAB_TOKEN = (rbw get "Gitlab Token")
    $env.GITHUB_TOKEN = (rbw get "Github Token")
    $env.NIX_CONFIG = $"access-tokens = github.com=($env.GITHUB_TOKEN) gitlab.com=PAT:($env.GITLAB_TOKEN)"
    $env.CACHIX_AUTH_TOKEN = (rbw get cachix --field "auth token")
    $env.CACHIX_SIGNING_KEY = (rbw get cachix --field "signing key")
}

def --env load-ssh-keys [] {
    if ("~/.config/rbw/config.json" | path exists) {
        rbw unlock

        if not (try { ssh-add -l | str contains "stdin" } catch { false }) {
            rbw get 'SSH syde' | ssh-add -
            rbw get 'SSH syde PQ' | ssh-add -
        }
    }
}

try { load-ssh-keys }
