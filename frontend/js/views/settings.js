import { apiRequest, buildAuthorizedUrl, clearSession } from '../api.js';
import { esc, formatDateFr, icons, toast } from '../utils.js';

export async function renderSettings(container, navigate, onLogout) {
  container.innerHTML = `<div class="boot-loader" style="min-height:40vh;"><div class="spinner"></div></div>`;
  try {
    const [meRes, journalRes] = await Promise.all([
      apiRequest('auth/me'),
      apiRequest('journal', { query: { limit: 40 } }),
    ]);
    const { user, settings, db_driver } = meRes.data;
    const logs = journalRes.data.journal;

    container.innerHTML = `
      <div class="sub-header">
        <button class="sub-header-back" id="back-home">${icons.back}</button>
        <h1>Profil &amp; Paramètres</h1>
      </div>

      <section class="card mb-16">
        <div class="flex-between">
          <div>
            <div class="fw-700" style="font-size:17px;">${esc(user.nom_complet)}</div>
            <div class="muted text-sm">Identifiant : <code>${esc(user.identifiant)}</code> · Base : <strong>${esc(db_driver.toUpperCase())}</strong></div>
          </div>
          <button class="btn btn-danger-outline btn-sm" id="btn-logout">Déconnexion</button>
        </div>
      </section>

      <section class="card mb-16">
        <h2 style="margin:0 0 12px;font-size:16.5px;">En-tête officiel &amp; signatures PDF</h2>
        <form id="settings-form">
          <div class="field">
            <label>Nom de l’association</label>
            <input class="input" name="association_nom" value="${esc(settings.association_nom)}" required />
          </div>
          <div class="form-row-2">
            <div class="field">
              <label>Nom du Trésorier</label>
              <input class="input" name="nom_tresorier" value="${esc(settings.nom_tresorier)}" placeholder="Affiché sous la signature" />
            </div>
            <div class="field">
              <label>Nom de l’Amiir</label>
              <input class="input" name="nom_president" value="${esc(settings.nom_president)}" placeholder="Affiché sous la signature" />
            </div>
          </div>
          <button class="btn btn-primary btn-block" type="submit">Enregistrer les paramètres</button>
        </form>
      </section>

      <section class="card mb-16">
        <h2 style="margin:0 0 12px;font-size:16.5px;">Changer le mot de passe</h2>
        <form id="pwd-form">
          <div class="field">
            <label>Ancien mot de passe</label>
            <input class="input" type="password" name="ancien_mot_de_passe" required />
          </div>
          <div class="field">
            <label>Nouveau mot de passe</label>
            <input class="input" type="password" name="nouveau_mot_de_passe" minlength="6" required />
          </div>
          <button class="btn btn-outline btn-block" type="submit">Mettre à jour le mot de passe</button>
        </form>
      </section>

      <section class="card mb-16">
        <h2 style="margin:0 0 8px;font-size:16.5px;">Sauvegarde de la base de données</h2>
        <p class="muted text-sm" style="margin:0 0 12px;">Téléchargez une copie complète des membres, collectes, cotisations, événements, soutiens et journal d’audit.</p>
        <div class="action-grid-2" style="margin-top:0;">
          <a class="btn btn-primary" href="${buildAuthorizedUrl('backup/download', { format: 'sql' })}">Sauvegarde SQL</a>
          <a class="btn btn-soft" href="${buildAuthorizedUrl('backup/download', { format: 'json' })}">Sauvegarde JSON</a>
        </div>
      </section>

      <section class="card">
        <h2 style="margin:0 0 12px;font-size:16.5px;">Journal d’activité (${logs.length})</h2>
        <div style="max-height:360px;overflow-y:auto;">
          ${logs.map((l) => `
            <div style="padding:10px 0;border-bottom:1px solid #F0EDE4;">
              <div class="fw-700" style="font-size:14px;">${esc(l.resume)}</div>
              <div class="muted" style="font-size:12px;">${esc(l.action.toUpperCase())} · ${esc(l.entite)} · ${formatDateFr(l.created_at)} ${esc(String(l.created_at || '').slice(11, 16))}</div>
            </div>
          `).join('')}
        </div>
      </section>
    `;

    container.querySelector('#back-home').addEventListener('click', () => navigate('home'));
    container.querySelector('#btn-logout').addEventListener('click', async () => {
      try { await apiRequest('auth/logout', { method: 'POST' }); } catch {}
      clearSession();
      onLogout();
    });
    container.querySelector('#settings-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      try {
        await apiRequest('settings', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
        toast('Paramètres PDF enregistrés.');
      } catch (err) { toast(err.message, 'error'); }
    });
    container.querySelector('#pwd-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      try {
        await apiRequest('auth/change-password', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
        toast('Mot de passe mis à jour.');
        e.target.reset();
      } catch (err) { toast(err.message, 'error'); }
    });
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}
