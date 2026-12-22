import { apiRequest, setSession } from '../api.js';
import { toast } from '../utils.js';

export function renderLogin(container, onSuccess) {
  container.innerHTML = `
    <div class="login-page">
      <div class="login-card">
        <div class="login-logo-img-wrap">
          <img src="assets/logo.jpg" alt="Logo Ahlou Suna" class="login-logo-img" />
        </div>
        <div class="muted text-sm fw-700" style="letter-spacing:0.06em;text-transform:uppercase;">Association</div>
        <h1 style="margin:2px 0 6px;font-size:28px;font-weight:800;letter-spacing:-0.025em;">Ahlou Suna</h1>
        <p class="muted" style="margin:0 0 22px;font-size:14px;">Espace réservé au trésorier pour la gestion des collectes, cotisations et soutiens.</p>

        <form id="login-form">
          <div class="field">
            <label for="login-ident">Identifiant</label>
            <input class="input" id="login-ident" type="text" value="tresorier" autocomplete="username" required />
          </div>
          <div class="field">
            <label for="login-pwd">Mot de passe</label>
            <input class="input" id="login-pwd" type="password" placeholder="••••••••" autocomplete="current-password" required />
          </div>
          <button class="btn btn-primary btn-block mt-12" type="submit" id="login-btn">Se connecter</button>
        </form>

        <div class="login-hint">
          <strong>Compte initial :</strong> identifiant <code>tresorier</code> · mot de passe <code>AhlouSuna2026!</code><br />
          Pensez à le modifier depuis le menu Profil après la première connexion.
        </div>
      </div>
    </div>`;

  const form = container.querySelector('#login-form');
  const btn = container.querySelector('#login-btn');
  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    const identifiant = container.querySelector('#login-ident').value.trim();
    const mot_de_passe = container.querySelector('#login-pwd').value;
    btn.disabled = true;
    btn.textContent = 'Connexion…';
    try {
      const res = await apiRequest('auth/login', {
        method: 'POST',
        body: { identifiant, mot_de_passe, device: 'Navigateur Web JS' },
      });
      setSession(res.data.token, res.data.user);
      toast('Bienvenue sur Ahlou Suna', 'success');
      onSuccess();
    } catch (err) {
      toast(err.message, 'error');
      btn.disabled = false;
      btn.textContent = 'Se connecter';
    }
  });
}
