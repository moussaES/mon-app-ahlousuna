import { apiRequest } from '../api.js';
import { esc, formatDateFr, formatFcfa, icons } from '../utils.js';

export async function renderHome(container, navigate) {
  container.innerHTML = `<div class="boot-loader" style="min-height:40vh;"><div class="spinner"></div></div>`;
  try {
    const res = await apiRequest('dashboard');
    const { collecte_en_cours: col, evenement_en_cours: evt, derniers_versements: derniers, settings } = res.data;

    const heroHtml = col ? `
      <section class="hero-card">
        <div class="hero-top">
          <span class="hero-pill">Collecte en cours</span>
          <span class="hero-status">${col.statut === 'ouverte' ? 'Ouverte' : 'Clôturée'}</span>
        </div>
        <h2 class="hero-title">${esc(col.nom)}</h2>
        <p class="hero-dates">Du ${formatDateFr(col.date_debut, false)} au ${formatDateFr(col.date_fin, false)}</p>
        <div class="hero-amount">
          <strong>${formatFcfa(col.total_fcfa)}</strong>
          <span>FCFA</span>
        </div>
        <div class="hero-meta">${col.nb_cotisations} cotisations · ${col.nb_membres} membres</div>
        <div class="hero-actions">
          <button class="btn btn-white" id="home-add-cot">+ Cotisation</button>
          <button class="btn btn-hero-outline" id="home-view-col">Voir la collecte</button>
        </div>
      </section>
    ` : `
      <section class="hero-card">
        <h2 class="hero-title">Aucune collecte en cours</h2>
        <p class="hero-dates">Créez votre première campagne de cotisation.</p>
        <button class="btn btn-white" id="home-new-col">+ Nouvelle collecte</button>
      </section>
    `;

    const evtHtml = evt ? `
      <section class="card event-home-card" id="home-evt-card">
        <div>
          <span class="badge badge-sand">Événement</span>
          <h3 class="event-home-title">${esc(evt.nom)} · ${formatDateFr(evt.date_evenement, false)}</h3>
          <div class="event-home-amount">${formatFcfa(evt.total_argent_fcfa)}<small>FCFA</small></div>
          <div class="event-home-meta">${evt.nb_soutiens} soutiens reçus${evt.nb_nature > 0 ? ` (dont ${evt.nb_nature} en nature)` : ''}</div>
        </div>
        <button class="btn btn-primary" id="home-add-soutien" type="button">+ Soutien</button>
      </section>
    ` : `
      <section class="card event-home-card" id="home-evt-empty">
        <div>
          <span class="badge badge-sand">Événement</span>
          <h3 class="event-home-title">Aucun événement actif</h3>
          <div class="event-home-meta">Créez un événement pour enregistrer les soutiens.</div>
        </div>
        <button class="btn btn-outline btn-sm" id="home-new-evt" type="button">+ Créer</button>
      </section>
    `;

    const rowsHtml = derniers.length ? derniers.map((v) => `
      <div class="list-row clickable" data-cid="${v.collecte_id}">
        <div class="row-main">
          <div class="row-title">${esc(v.nom)}</div>
          <div class="row-sub">${esc(v.mode_label)} · ${esc(v.heure || formatDateFr(v.date, false))}</div>
        </div>
        <div class="row-amount">${formatFcfa(v.montant_fcfa)}<small>FCFA</small></div>
      </div>
    `).join('') : `<div class="empty-state">Aucun versement récent.</div>`;

    container.innerHTML = `
      <header class="home-header">
        <div class="gap-8" style="gap:12px;">
          <img src="assets/logo.jpg" alt="Logo Ahlou Suna" class="brand-avatar" />
          <div>
            <div class="eyebrow">Association</div>
            <h1>${esc(settings?.association_nom || 'Ahlou Suna')}</h1>
          </div>
        </div>
        <button class="icon-circle-btn" id="home-profile-btn" title="Profil et paramètres" aria-label="Profil">
          ${icons.user}
        </button>
      </header>

      ${heroHtml}
      ${evtHtml}

      <div class="section-head">
        <h2>Derniers versements</h2>
        ${col ? `<span class="section-link" id="home-see-all">Tout voir</span>` : ''}
      </div>
      <div class="list-card">${rowsHtml}</div>
    `;

    container.querySelector('#home-profile-btn')?.addEventListener('click', () => navigate('settings'));
    container.querySelector('#home-add-cot')?.addEventListener('click', () => navigate(`cotisation/new?collecte_id=${col.id}`));
    container.querySelector('#home-view-col')?.addEventListener('click', () => navigate(`collectes/${col.id}`));
    container.querySelector('#home-new-col')?.addEventListener('click', () => navigate('collectes'));
    container.querySelector('#home-see-all')?.addEventListener('click', () => navigate(`collectes/${col.id}`));
    container.querySelector('#home-evt-card')?.addEventListener('click', (e) => {
      if (e.target.closest('#home-add-soutien')) {
        navigate(`soutien/new?evenement_id=${evt.id}`);
      } else {
        navigate(`evenements/${evt.id}`);
      }
    });
    container.querySelector('#home-new-evt')?.addEventListener('click', () => navigate('evenements'));
    container.querySelectorAll('.list-row[data-cid]').forEach((el) => {
      el.addEventListener('click', () => navigate(`collectes/${el.dataset.cid}`));
    });
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}
