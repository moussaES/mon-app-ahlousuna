import { apiRequest } from '../api.js';
import { esc, icons, todayIso, toast } from '../utils.js';

export async function renderCotisationForm(container, params, navigate) {
  container.innerHTML = `<div class="boot-loader" style="min-height:40vh;"><div class="spinner"></div></div>`;
  try {
    const [colRes, memRes] = await Promise.all([
      apiRequest('collectes'),
      apiRequest('membres', { query: { statut: 'actif' } }),
    ]);

    const openCollectes = colRes.data.collectes.filter((c) => c.statut === 'ouverte');
    const membres = memRes.data.membres;

    if (!openCollectes.length) {
      container.innerHTML = `
        <div class="sub-header">
          <button class="sub-header-back" id="back-btn">${icons.close}</button>
          <h1>Nouvelle cotisation</h1>
        </div>
        <div class="card empty-state">
          Aucune collecte ouverte actuellement.<br />Créez ou rouvrez une collecte avant de saisir un versement.
        </div>`;
      container.querySelector('#back-btn').addEventListener('click', () => navigate('home'));
      return;
    }

    const defaultCollecteId = Number(params.get('collecte_id')) || openCollectes[0].id;
    let selectedMode = 'wave';
    let selectedMembreId = membres[0]?.id || 0;

    container.innerHTML = `
      <div class="sub-header">
        <button class="sub-header-back" id="close-form" aria-label="Fermer">${icons.close}</button>
        <h1>Nouvelle cotisation</h1>
      </div>

      <form id="cot-form" class="card" style="padding:20px;">
        <div class="field">
          <label for="cot-collecte">Collecte</label>
          <select class="select" id="cot-collecte" name="collecte_id">
            ${openCollectes.map((c) => `<option value="${c.id}" ${c.id === defaultCollecteId ? 'selected' : ''}>${esc(c.nom)}</option>`).join('')}
          </select>
        </div>

        <div class="field" style="position:relative;">
          <label for="cot-membre-search">Membre</label>
          <input class="input" id="cot-membre-search" type="text" value="${esc(membres[0]?.nom_complet || '')}" placeholder="Rechercher un membre..." autocomplete="off" />
          <input type="hidden" id="cot-membre-id" name="membre_id" value="${selectedMembreId}" />
          <div id="member-suggest" class="member-suggestions" style="display:none;"></div>
        </div>

        <div class="field">
          <label for="cot-montant">Montant (FCFA)</label>
          <input class="input input-amount" id="cot-montant" name="montant_fcfa" type="number" inputmode="numeric" min="1" placeholder="25 000" required />
        </div>

        <div class="field">
          <label>Mode de paiement</label>
          <div class="radio-cards" id="mode-cards">
            <button type="button" class="radio-card" data-mode="especes"><span class="radio-dot"></span>Espèces</button>
            <button type="button" class="radio-card active" data-mode="wave"><span class="radio-dot"></span>Wave</button>
            <button type="button" class="radio-card" data-mode="orange_money"><span class="radio-dot"></span>Orange M.</button>
          </div>
        </div>

        <div class="form-row-2">
          <div class="field" id="ref-field">
            <label for="cot-ref">Référence de transaction</label>
            <input class="input" id="cot-ref" name="reference_transaction" placeholder="Ex : T-48213907" />
          </div>
          <div class="field">
            <label for="cot-date">Date</label>
            <input class="input" id="cot-date" name="date_versement" type="date" value="${todayIso()}" required />
          </div>
        </div>

        <button class="btn btn-primary btn-block mt-16" type="submit" data-mode="close" id="btn-save-cot">Enregistrer la cotisation</button>
        <div style="text-align:center;margin-top:8px;">
          <button class="btn-text" type="button" id="btn-save-another">Enregistrer et en saisir une autre</button>
        </div>
      </form>
    `;

    container.querySelector('#close-form').addEventListener('click', () => navigate('home'));

    // Autocomplete membre fluide (gère 500+ membres facilement)
    const searchInput = container.querySelector('#cot-membre-search');
    const hiddenId = container.querySelector('#cot-membre-id');
    const suggestBox = container.querySelector('#member-suggest');

    function showSuggestions(q) {
      const term = q.trim().toLowerCase();
      const filtered = term
        ? membres.filter((m) => m.nom_complet.toLowerCase().includes(term) || (m.telephone || '').includes(term))
        : membres.slice(0, 12);
      if (!filtered.length) {
        suggestBox.innerHTML = `<div style="padding:10px 14px;color:var(--muted);font-size:13.5px;">Aucun membre trouvé.</div>`;
      } else {
        suggestBox.innerHTML = filtered.slice(0, 20).map((m) => `
          <button type="button" data-id="${m.id}" data-nom="${esc(m.nom_complet)}">
            <strong>${esc(m.nom_complet)}</strong>
            <span class="muted">${esc(m.telephone || m.quartier || '')}</span>
          </button>
        `).join('');
        suggestBox.querySelectorAll('button').forEach((b) => {
          b.addEventListener('click', () => {
            selectedMembreId = Number(b.dataset.id);
            hiddenId.value = String(selectedMembreId);
            searchInput.value = b.dataset.nom;
            suggestBox.style.display = 'none';
          });
        });
      }
      suggestBox.style.display = 'block';
    }

    searchInput.addEventListener('focus', () => showSuggestions(searchInput.value));
    searchInput.addEventListener('input', () => {
      hiddenId.value = '';
      showSuggestions(searchInput.value);
    });
    document.addEventListener('click', (e) => {
      if (!e.target.closest('#cot-membre-search') && !e.target.closest('#member-suggest')) {
        suggestBox.style.display = 'none';
      }
    }, { once: false });

    // Radio mode cards
    const refField = container.querySelector('#ref-field');
    container.querySelectorAll('#mode-cards .radio-card').forEach((card) => {
      card.addEventListener('click', () => {
        selectedMode = card.dataset.mode;
        container.querySelectorAll('#mode-cards .radio-card').forEach((c) => c.classList.toggle('active', c === card));
        refField.style.opacity = selectedMode === 'especes' ? '0.55' : '1';
      });
    });

    async function submitForm(stayOnPage) {
      const collecteId = Number(container.querySelector('#cot-collecte').value);
      const membreId = Number(hiddenId.value);
      const montant = Number(container.querySelector('#cot-montant').value);
      const ref = container.querySelector('#cot-ref').value.trim();
      const dateV = container.querySelector('#cot-date').value;

      if (!membreId) {
        toast('Veuillez sélectionner un membre dans la liste.', 'error');
        searchInput.focus();
        return;
      }
      if (!montant || montant <= 0) {
        toast('Veuillez saisir un montant valide en FCFA.', 'error');
        container.querySelector('#cot-montant').focus();
        return;
      }

      const btn = container.querySelector('#btn-save-cot');
      btn.disabled = true;
      try {
        await apiRequest('cotisations', {
          method: 'POST',
          body: {
            collecte_id: collecteId,
            membre_id: membreId,
            montant_fcfa: montant,
            mode_paiement: selectedMode,
            reference_transaction: ref,
            date_versement: dateV,
          },
        });
        toast('Cotisation enregistrée !');
        if (stayOnPage) {
          container.querySelector('#cot-montant').value = '';
          container.querySelector('#cot-ref').value = '';
          searchInput.value = '';
          hiddenId.value = '';
          searchInput.focus();
          btn.disabled = false;
        } else {
          navigate(`collectes/${collecteId}`);
        }
      } catch (err) {
        toast(err.message, 'error');
        btn.disabled = false;
      }
    }

    container.querySelector('#cot-form').addEventListener('submit', (e) => {
      e.preventDefault();
      submitForm(false);
    });
    container.querySelector('#btn-save-another').addEventListener('click', () => submitForm(true));
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}
