import { apiRequest, buildAuthorizedUrl } from '../api.js';
import { esc, formatDateFr, formatFcfa, icons, openModal, todayIso, toast } from '../utils.js';

export async function renderEvenementsList(container, navigate) {
  container.innerHTML = `<div class="boot-loader" style="min-height:40vh;"><div class="spinner"></div></div>`;
  try {
    const res = await apiRequest('evenements');
    const evts = res.data.evenements;

    const rowsHtml = evts.length ? evts.map((e) => `
      <div class="list-row clickable" data-id="${e.id}">
        <div class="row-main">
          <div class="gap-8">
            <span class="row-title">${esc(e.nom)}</span>
            <span class="badge ${e.statut === 'ouvert' ? 'badge-open' : 'badge-closed'}">
              ${e.statut === 'ouvert' ? 'Ouvert' : 'Clôturé'}
            </span>
          </div>
          <div class="row-sub">${formatDateFr(e.date_evenement)} · ${esc(e.lieu || 'Lieu non précisé')} · ${e.nb_soutiens} soutiens${e.nb_nature > 0 ? ` (${e.nb_nature} en nature)` : ''}</div>
        </div>
        <div class="row-amount">${formatFcfa(e.total_argent_fcfa)}<small>FCFA</small></div>
      </div>
    `).join('') : `<div class="empty-state">Aucun événement enregistré.</div>`;

    container.innerHTML = `
      <div class="flex-between mb-16">
        <h1 style="margin:0;font-size:24px;font-weight:800;letter-spacing:-0.02em;">Événements</h1>
        <button class="btn btn-primary btn-sm" id="btn-new-evt">+ Nouvel événement</button>
      </div>
      <div class="list-card">${rowsHtml}</div>
    `;

    container.querySelectorAll('.list-row[data-id]').forEach((el) => {
      el.addEventListener('click', () => navigate(`evenements/${el.dataset.id}`));
    });
    container.querySelector('#btn-new-evt').addEventListener('click', () => openNewEventModal(navigate));
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}

function openNewEventModal(navigate) {
  openModal('Nouvel événement', `
    <form id="new-evt-form">
      <div class="field">
        <label>Nom de l’événement</label>
        <input class="input" name="nom" placeholder="Ex : Ziar annuel, Conférence…" required />
      </div>
      <div class="form-row-2">
        <div class="field">
          <label>Date</label>
          <input class="input" type="date" name="date_evenement" value="${todayIso()}" required />
        </div>
        <div class="field">
          <label>Lieu</label>
          <input class="input" name="lieu" placeholder="Ex : Siège Ahlou Suna" />
        </div>
      </div>
      <div class="field">
        <label>Note (facultatif)</label>
        <textarea class="textarea" name="note" rows="2"></textarea>
      </div>
      <button class="btn btn-primary btn-block" type="submit">Créer l’événement</button>
    </form>
  `, (body, close) => {
    body.querySelector('#new-evt-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      try {
        const res = await apiRequest('evenements', {
          method: 'POST',
          body: Object.fromEntries(new FormData(e.target).entries()),
        });
        toast('Événement créé avec succès.');
        close();
        navigate(`evenements/${res.data.evenement.id}`);
      } catch (err) {
        toast(err.message, 'error');
      }
    });
  });
}

export async function renderEvenementDetail(container, id, navigate) {
  let activeTab = 'argent';
  let searchQuery = '';

  async function load() {
    const res = await apiRequest(`evenements/${id}`, { query: { q: searchQuery } });
    const { evenement: evt, stats, soutiens_argent: argent, soutiens_nature: nature } = res.data;
    const isClosed = evt.statut === 'cloture';

    const argentHtml = argent.length ? argent.map((s) => `
      <div class="list-row clickable" data-sid="${s.id}">
        <div class="row-main">
          <div class="row-title">${esc(s.nom_donateur)} <span class="badge ${s.est_membre ? 'badge-open' : 'badge-closed'}" style="font-size:11px;padding:2px 8px;">${s.est_membre ? 'Membre' : 'Non-membre'}</span></div>
          <div class="row-sub">${esc(s.mode_label)} · ${formatDateFr(s.date_soutien, false)}${s.reference_transaction ? ` · Réf ${esc(s.reference_transaction)}` : ''}</div>
        </div>
        <div class="row-amount">${formatFcfa(s.montant_fcfa)}<small>FCFA</small></div>
      </div>
    `).join('') : `<div class="empty-state">Aucun soutien en argent enregistré.</div>`;

    const natureHtml = nature.length ? nature.map((s) => `
      <div class="list-row clickable" data-sid="${s.id}">
        <div class="row-main">
          <div class="row-title">${esc(s.nature_don)}</div>
          <div class="row-sub">${esc(s.nom_donateur)} · ${s.quantite ? esc(s.quantite) : 'Quantité non précisée'}</div>
        </div>
        <div class="row-amount" style="font-size:13.5px;">
          ${s.valeur_estimee_fcfa ? `<span class="badge badge-sand">≈ ${formatFcfa(s.valeur_estimee_fcfa)} FCFA</span>` : `<span class="badge badge-sand">En nature</span>`}
        </div>
      </div>
    `).join('') : `<div class="empty-state">Aucun don en nature enregistré.</div>`;

    container.innerHTML = `
      <div class="sub-header">
        <button class="sub-header-back" id="back-evts" aria-label="Retour">${icons.back}</button>
        <h1>${esc(evt.nom)}</h1>
        <span class="badge ${isClosed ? 'badge-closed' : 'badge-open'}">${isClosed ? 'Clôturé' : 'Ouvert'}</span>
      </div>

      <section class="summary-panel">
        <div class="flex-between">
          <div>
            <div class="summary-label">${formatDateFr(evt.date_evenement)} · ${esc(evt.lieu || 'Lieu non précisé')}</div>
            <div class="summary-total" style="margin-bottom:8px;">${formatFcfa(stats.total_argent_fcfa)}<small>FCFA</small></div>
          </div>
          ${!isClosed ? `<button class="btn btn-primary btn-sm" id="btn-add-soutien">+ Soutien</button>` : ''}
        </div>
        <div class="mode-tiles">
          <div class="mode-tile"><span>Espèces</span><strong>${formatFcfa(stats.par_mode.especes.montant)}</strong></div>
          <div class="mode-tile"><span>Wave</span><strong>${formatFcfa(stats.par_mode.wave.montant)}</strong></div>
          <div class="mode-tile"><span>Orange Money</span><strong>${formatFcfa(stats.par_mode.orange_money.montant)}</strong></div>
        </div>
        ${stats.nb_soutiens_nature > 0 ? `<div class="muted text-sm mt-12">Les ${stats.nb_soutiens_nature} don(s) en nature sont listés à part et exclus du total en argent.</div>` : ''}
      </section>

      <div class="tab-pills">
        <button class="tab-pill ${activeTab === 'argent' ? 'active' : ''}" data-tab="argent">En argent (${stats.nb_soutiens_argent})</button>
        <button class="tab-pill ${activeTab === 'nature' ? 'active' : ''}" data-tab="nature">En nature (${stats.nb_soutiens_nature})</button>
      </div>

      <div class="search-box">
        ${icons.search}
        <input type="text" id="evt-search" value="${esc(searchQuery)}" placeholder="Rechercher un donateur ou un don" />
      </div>

      <div class="list-card">${activeTab === 'argent' ? argentHtml : natureHtml}</div>

      <div class="action-grid-2">
        <button class="btn btn-outline" id="btn-evt-fiche">Fiche PDF</button>
        ${isClosed
          ? `<button class="btn btn-primary" id="btn-evt-rapport">Rapport de clôture</button>`
          : `<button class="btn btn-primary" id="btn-evt-cloturer">Clôturer</button>`}
      </div>
      ${isClosed ? `<div class="mt-12" style="text-align:center;"><button class="btn-text" id="btn-evt-reouvrir">Rouvrir cet événement</button></div>` : ''}
    `;

    container.querySelector('#back-evts').addEventListener('click', () => navigate('evenements'));
    container.querySelector('#btn-add-soutien')?.addEventListener('click', () => navigate(`soutien/new?evenement_id=${evt.id}`));
    container.querySelectorAll('.tab-pill').forEach((b) => {
      b.addEventListener('click', () => { activeTab = b.dataset.tab; load(); });
    });

    const sInput = container.querySelector('#evt-search');
    let timer;
    sInput.addEventListener('input', (e) => {
      clearTimeout(timer);
      searchQuery = e.target.value;
      timer = setTimeout(() => load(), 220);
    });

    const all = [...argent, ...nature];
    container.querySelectorAll('.list-row[data-sid]').forEach((row) => {
      row.addEventListener('click', () => {
        const s = all.find((x) => String(x.id) === row.dataset.sid);
        if (s && !isClosed) openSoutienActionModal(s, load);
      });
    });

    container.querySelector('#btn-evt-fiche').addEventListener('click', () => {
      window.open(buildAuthorizedUrl(`reports/evenements/${evt.id}/fiche`), '_blank', 'noopener');
    });
    container.querySelector('#btn-evt-rapport')?.addEventListener('click', () => {
      window.open(buildAuthorizedUrl(`reports/evenements/${evt.id}/rapport`), '_blank', 'noopener');
    });
    container.querySelector('#btn-evt-cloturer')?.addEventListener('click', async () => {
      if (!confirm(`Clôturer l’événement « ${evt.nom} » ?`)) return;
      try {
        await apiRequest(`evenements/${evt.id}/cloturer`, { method: 'POST' });
        toast('Événement clôturé.');
        load();
      } catch (err) { toast(err.message, 'error'); }
    });
    container.querySelector('#btn-evt-reouvrir')?.addEventListener('click', async () => {
      if (!confirm(`Rouvrir l’événement « ${evt.nom} » ?`)) return;
      try {
        await apiRequest(`evenements/${evt.id}/reouvrir`, { method: 'POST' });
        toast('Événement rouvert.');
        load();
      } catch (err) { toast(err.message, 'error'); }
    });
  }

  try {
    await load();
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}

function openSoutienActionModal(s, onUpdated) {
  openModal(s.type_soutien === 'nature' ? 'Don en nature' : 'Soutien en argent', `
    <div class="summary-panel" style="padding:14px;background:var(--surface-soft);border:none;">
      <div class="fw-700">${esc(s.nom_donateur)}</div>
      <div class="mt-12" style="font-size:22px;font-weight:800;">
        ${s.type_soutien === 'argent' ? `${formatFcfa(s.montant_fcfa)} FCFA` : `${esc(s.nature_don)} (${esc(s.quantite || '—')})`}
      </div>
      <div class="muted text-sm">${s.est_membre ? 'Membre de l’association' : 'Non-membre'} · ${formatDateFr(s.date_soutien)}</div>
    </div>
    <button class="btn btn-danger-outline btn-block" id="btn-cancel-soutien">Annuler ce soutien (avec trace)</button>
  `, (body, close) => {
    body.querySelector('#btn-cancel-soutien').addEventListener('click', async () => {
      const motif = prompt('Motif de l’annulation :', 'Erreur de saisie');
      if (motif === null) return;
      try {
        await apiRequest(`soutiens/${s.id}/annuler`, { method: 'POST', body: { motif } });
        toast('Soutien annulé et conservé dans le journal.');
        close();
        onUpdated();
      } catch (err) { toast(err.message, 'error'); }
    });
  });
}
