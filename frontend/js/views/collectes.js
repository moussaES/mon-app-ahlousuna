import { apiRequest, buildAuthorizedUrl } from '../api.js';
import { esc, formatDateFr, formatFcfa, icons, openModal, todayIso, toast } from '../utils.js';

export async function renderCollectesList(container, navigate) {
  container.innerHTML = `<div class="boot-loader" style="min-height:40vh;"><div class="spinner"></div></div>`;
  try {
    const res = await apiRequest('collectes');
    const collectes = res.data.collectes;

    const listHtml = collectes.length ? collectes.map((c) => `
      <div class="list-row clickable" data-id="${c.id}">
        <div class="row-main">
          <div class="gap-8">
            <span class="row-title">${esc(c.nom)}</span>
            <span class="badge ${c.statut === 'ouverte' ? 'badge-open' : 'badge-closed'}">
              ${c.statut === 'ouverte' ? 'Ouverte' : 'Clôturée'}
            </span>
          </div>
          <div class="row-sub">Du ${formatDateFr(c.date_debut, false)} au ${formatDateFr(c.date_fin, true)} · ${c.nb_cotisations} cotisations · ${c.nb_membres} membres</div>
        </div>
        <div class="row-amount">${formatFcfa(c.total_fcfa)}<small>FCFA</small></div>
      </div>
    `).join('') : `<div class="empty-state">Aucune collecte enregistrée.</div>`;

    container.innerHTML = `
      <div class="flex-between mb-16">
        <h1 style="margin:0;font-size:24px;font-weight:800;letter-spacing:-0.02em;">Collectes</h1>
        <button class="btn btn-primary btn-sm" id="btn-new-collecte">+ Nouvelle collecte</button>
      </div>
      <div class="list-card">${listHtml}</div>
    `;

    container.querySelectorAll('.list-row[data-id]').forEach((el) => {
      el.addEventListener('click', () => navigate(`collectes/${el.dataset.id}`));
    });
    container.querySelector('#btn-new-collecte').addEventListener('click', () => openNewCollecteModal(navigate));
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}

function openNewCollecteModal(navigate) {
  openModal('Nouvelle collecte', `
    <form id="new-col-form">
      <div class="field">
        <label>Nom de la collecte</label>
        <input class="input" name="nom" placeholder="Ex : Collecte Ramadan 2027" required />
      </div>
      <div class="form-row-2">
        <div class="field">
          <label>Date de début</label>
          <input class="input" type="date" name="date_debut" value="${todayIso()}" required />
        </div>
        <div class="field">
          <label>Date de fin</label>
          <input class="input" type="date" name="date_fin" value="${todayIso()}" required />
        </div>
      </div>
      <div class="field">
        <label>Objectif en FCFA (facultatif)</label>
        <input class="input" type="number" min="0" name="objectif_fcfa" placeholder="Ex : 1500000" />
      </div>
      <div class="field">
        <label>Note (facultatif)</label>
        <textarea class="textarea" name="note" rows="2" placeholder="Description ou destination des fonds"></textarea>
      </div>
      <button class="btn btn-primary btn-block" type="submit">Créer la collecte</button>
    </form>
  `, (body, close) => {
    body.querySelector('#new-col-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const fd = new FormData(e.target);
      try {
        const res = await apiRequest('collectes', {
          method: 'POST',
          body: Object.fromEntries(fd.entries()),
        });
        toast('Collecte créée avec succès.');
        close();
        navigate(`collectes/${res.data.collecte.id}`);
      } catch (err) {
        toast(err.message, 'error');
      }
    });
  });
}

export async function renderCollecteDetail(container, id, navigate) {
  let activeTab = 'versements';
  let searchQuery = '';
  let includeCancelled = false;

  async function load() {
    const res = await apiRequest(`collectes/${id}`, {
      query: { q: searchQuery, include_cancelled: includeCancelled ? 1 : 0 },
    });
    const { collecte: col, stats, cotisations, non_cotisants: nonCot } = res.data;
    const isClosed = col.statut === 'cloturee';

    const versementsHtml = cotisations.length ? cotisations.map((c) => `
      <div class="list-row clickable ${c.annulee ? 'cancelled' : ''}" data-cot-id="${c.id}">
        <div class="row-main">
          <div class="row-title">${esc(c.membre_nom)} ${c.annulee ? '<span class="badge badge-danger">Annulée</span>' : ''}</div>
          <div class="row-sub">${esc(c.mode_label)} · ${formatDateFr(c.date_versement, false)}${c.reference_transaction ? ` · Réf ${esc(c.reference_transaction)}` : ''}</div>
        </div>
        <div class="row-amount">${formatFcfa(c.montant_fcfa)}<small>FCFA</small></div>
      </div>
    `).join('') : `<div class="empty-state">Aucune cotisation trouvée.</div>`;

    const nonCotHtml = nonCot.length ? nonCot.map((m) => `
      <div class="list-row">
        <div class="row-main">
          <div class="row-title">${esc(m.nom_complet)}</div>
          <div class="row-sub">${esc(m.telephone || 'Sans téléphone')}${m.quartier ? ` · ${esc(m.quartier)}` : ''}</div>
        </div>
        <div class="gap-8">
          ${m.telephone ? `<a class="btn btn-soft btn-sm" href="tel:${esc(m.telephone.replace(/\s+/g, ''))}">Appeler</a>` : ''}
          ${m.whatsapp_phone ? `<a class="btn btn-outline btn-sm" target="_blank" rel="noopener" href="https://wa.me/${esc(m.whatsapp_phone)}?text=${encodeURIComponent(`Assalamou Aleykoum ${m.nom_complet}, petit rappel amical pour la ${col.nom} de l'association Ahlou Suna.`)}">WhatsApp</a>` : ''}
        </div>
      </div>
    `).join('') : `<div class="empty-state">Tous les membres actifs ont cotisé !</div>`;

    container.innerHTML = `
      <div class="sub-header">
        <button class="sub-header-back" id="back-collectes" aria-label="Retour">${icons.back}</button>
        <h1>${esc(col.nom)}</h1>
        <span class="badge ${isClosed ? 'badge-closed' : 'badge-open'}">${isClosed ? 'Clôturée' : 'Ouverte'}</span>
      </div>

      <section class="summary-panel">
        <div class="flex-between">
          <div class="summary-label">Total collecté · ${stats.nb_cotisations} cotisations</div>
          ${!isClosed ? `<button class="btn btn-primary btn-sm" id="btn-add-cot-detail">+ Cotisation</button>` : ''}
        </div>
        <div class="summary-total">${formatFcfa(stats.total_fcfa)}<small>FCFA</small></div>
        <div class="mode-tiles">
          <div class="mode-tile">
            <span>Espèces</span>
            <strong>${formatFcfa(stats.par_mode.especes.montant)}</strong>
          </div>
          <div class="mode-tile">
            <span>Wave</span>
            <strong>${formatFcfa(stats.par_mode.wave.montant)}</strong>
          </div>
          <div class="mode-tile">
            <span>Orange Money</span>
            <strong>${formatFcfa(stats.par_mode.orange_money.montant)}</strong>
          </div>
        </div>
      </section>

      <div class="tab-pills">
        <button class="tab-pill ${activeTab === 'versements' ? 'active' : ''}" data-tab="versements">Versements (${stats.nb_cotisations})</button>
        <button class="tab-pill ${activeTab === 'non-cotisants' ? 'active' : ''}" data-tab="non-cotisants">Non cotisants (${stats.nb_non_cotisants})</button>
      </div>

      ${activeTab === 'versements' ? `
        <div class="search-box">
          ${icons.search}
          <input type="text" id="col-search" value="${esc(searchQuery)}" placeholder="Rechercher un membre" />
        </div>
        <label class="check-row text-sm muted">
          <input type="checkbox" id="toggle-cancelled" ${includeCancelled ? 'checked' : ''} />
          Afficher aussi les versements annulés (exclus des totaux)
        </label>
        <div class="list-card">${versementsHtml}</div>
      ` : `
        <div class="list-card">${nonCotHtml}</div>
      `}

      <div class="action-grid-2">
        <button class="btn btn-outline" id="btn-fiche-pdf">Fiche PDF</button>
        ${isClosed
          ? `<button class="btn btn-primary" id="btn-rapport-pdf">Rapport de clôture</button>`
          : `<button class="btn btn-primary" id="btn-cloturer">Clôturer</button>`}
      </div>

      ${isClosed ? `
        <div class="mt-12" style="text-align:center;">
          <button class="btn-text" id="btn-reouvrir">Rouvrir cette collecte en cas d’erreur</button>
        </div>
      ` : `
        <div class="mt-12" style="text-align:center;">
          <button class="btn-text muted" id="btn-preview-rapport">Aperçu du rapport de clôture PDF</button>
        </div>
      `}
    `;

    container.querySelector('#back-collectes').addEventListener('click', () => navigate('collectes'));
    container.querySelector('#btn-add-cot-detail')?.addEventListener('click', () => navigate(`cotisation/new?collecte_id=${col.id}`));

    container.querySelectorAll('.tab-pill').forEach((btn) => {
      btn.addEventListener('click', () => {
        activeTab = btn.dataset.tab;
        load();
      });
    });

    const searchInput = container.querySelector('#col-search');
    if (searchInput) {
      let timer;
      searchInput.addEventListener('input', (e) => {
        clearTimeout(timer);
        searchQuery = e.target.value;
        timer = setTimeout(() => load(), 220);
      });
    }

    container.querySelector('#toggle-cancelled')?.addEventListener('change', (e) => {
      includeCancelled = e.target.checked;
      load();
    });

    container.querySelectorAll('.list-row[data-cot-id]').forEach((row) => {
      row.addEventListener('click', () => {
        const cot = cotisations.find((x) => String(x.id) === row.dataset.cotId);
        if (cot) openCotisationActionModal(cot, isClosed, load);
      });
    });

    container.querySelector('#btn-fiche-pdf').addEventListener('click', () => {
      window.open(buildAuthorizedUrl(`reports/collectes/${col.id}/fiche`), '_blank', 'noopener');
    });
    container.querySelector('#btn-rapport-pdf')?.addEventListener('click', () => {
      window.open(buildAuthorizedUrl(`reports/collectes/${col.id}/rapport`), '_blank', 'noopener');
    });
    container.querySelector('#btn-preview-rapport')?.addEventListener('click', () => {
      window.open(buildAuthorizedUrl(`reports/collectes/${col.id}/rapport`), '_blank', 'noopener');
    });

    container.querySelector('#btn-cloturer')?.addEventListener('click', async () => {
      if (!confirm(`Clôturer la collecte « ${col.nom} » ?\nElle n’acceptera plus de saisie et le rapport final sera figé.`)) return;
      try {
        await apiRequest(`collectes/${col.id}/cloturer`, { method: 'POST' });
        toast('Collecte clôturée ! Le rapport PDF est prêt.');
        await load();
      } catch (err) {
        toast(err.message, 'error');
      }
    });

    container.querySelector('#btn-reouvrir')?.addEventListener('click', async () => {
      if (!confirm(`Rouvrir la collecte « ${col.nom} » ? Cette action est enregistrée dans le journal.`)) return;
      try {
        await apiRequest(`collectes/${col.id}/reouvrir`, { method: 'POST' });
        toast('Collecte rouverte.');
        await load();
      } catch (err) {
        toast(err.message, 'error');
      }
    });
  }

  try {
    await load();
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}

function openCotisationActionModal(cot, isClosed, onUpdated) {
  openModal('Détail du versement', `
    <div class="summary-panel" style="padding:14px;background:var(--surface-soft);border:none;">
      <div class="fw-700" style="font-size:16px;">${esc(cot.membre_nom)}</div>
      <div class="summary-total" style="font-size:26px;margin:4px 0;">${formatFcfa(cot.montant_fcfa)}<small>FCFA</small></div>
      <div class="muted text-sm">${esc(cot.mode_label)} · ${formatDateFr(cot.date_versement)} ${cot.reference_transaction ? `· Réf ${esc(cot.reference_transaction)}` : ''}</div>
      ${cot.annulee ? `<div class="mt-12"><span class="badge badge-danger">Annulée : ${esc(cot.motif_annulation || 'Erreur')}</span></div>` : ''}
    </div>
    ${!isClosed && !cot.annulee ? `
      <form id="edit-cot-form">
        <div class="field">
          <label>Montant (FCFA)</label>
          <input class="input" type="number" name="montant_fcfa" value="${cot.montant_fcfa}" min="1" required />
        </div>
        <div class="form-row-2">
          <div class="field">
            <label>Mode de paiement</label>
            <select class="select" name="mode_paiement">
              <option value="especes" ${cot.mode_paiement === 'especes' ? 'selected' : ''}>Espèces</option>
              <option value="wave" ${cot.mode_paiement === 'wave' ? 'selected' : ''}>Wave</option>
              <option value="orange_money" ${cot.mode_paiement === 'orange_money' ? 'selected' : ''}>Orange Money</option>
            </select>
          </div>
          <div class="field">
            <label>Date</label>
            <input class="input" type="date" name="date_versement" value="${cot.date_versement}" required />
          </div>
        </div>
        <div class="field">
          <label>Référence de transaction</label>
          <input class="input" name="reference_transaction" value="${esc(cot.reference_transaction || '')}" />
        </div>
        <button class="btn btn-primary btn-block" type="submit">Enregistrer la modification</button>
      </form>
      <hr style="border:none;border-top:1px solid var(--border);margin:16px 0;" />
      <button class="btn btn-danger-outline btn-block" id="btn-cancel-cot">Annuler ce versement (avec trace)</button>
    ` : `<p class="muted text-sm">${isClosed ? 'Collecte clôturée : ce versement est figé.' : 'Ce versement annulé est conservé dans le journal d’audit.'}</p>`}
  `, (body, close) => {
    body.querySelector('#edit-cot-form')?.addEventListener('submit', async (e) => {
      e.preventDefault();
      try {
        await apiRequest(`cotisations/${cot.id}`, {
          method: 'PUT',
          body: Object.fromEntries(new FormData(e.target).entries()),
        });
        toast('Cotisation modifiée (trace enregistrée).');
        close();
        onUpdated();
      } catch (err) {
        toast(err.message, 'error');
      }
    });
    body.querySelector('#btn-cancel-cot')?.addEventListener('click', async () => {
      const motif = prompt('Motif de l’annulation :', 'Erreur de saisie');
      if (motif === null) return;
      try {
        await apiRequest(`cotisations/${cot.id}/annuler`, { method: 'POST', body: { motif } });
        toast('Cotisation annulée et conservée dans le journal.');
        close();
        onUpdated();
      } catch (err) {
        toast(err.message, 'error');
      }
    });
  });
}
