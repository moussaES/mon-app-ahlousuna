import { getToken } from './api.js';
import { icons } from './utils.js';
import { renderLogin } from './views/auth.js';
import { renderCollecteDetail, renderCollectesList } from './views/collectes.js';
import { renderCotisationForm } from './views/cotisation_form.js';
import { renderEvenementDetail, renderEvenementsList } from './views/evenements.js';
import { renderHome } from './views/home.js';
import { renderMembres } from './views/membres.js';
import { renderSettings } from './views/settings.js';
import { renderSoutienForm } from './views/soutien_form.js';

const appEl = document.getElementById('app');

function navigate(hashRoute) {
  window.location.hash = `#/${hashRoute.replace(/^#?\/?/, '')}`;
}

function getActiveSection(path) {
  if (path.startsWith('collectes') || path.startsWith('cotisation')) return 'collectes';
  if (path.startsWith('evenements') || path.startsWith('soutien')) return 'evenements';
  if (path.startsWith('membres')) return 'membres';
  if (path.startsWith('settings')) return 'settings';
  return 'home';
}

function renderShell(activeSection) {
  const navItems = [
    { key: 'home', label: 'Accueil', icon: icons.home },
    { key: 'collectes', label: 'Collectes', icon: icons.card },
    { key: 'evenements', label: 'Événements', icon: icons.calendar },
    { key: 'membres', label: 'Membres', icon: icons.users },
  ];

  const isModalForm = window.location.hash.includes('/new');

  appEl.innerHTML = `
    <div class="shell">
      <aside class="sidebar">
        <div class="sidebar-brand">
          <div class="gap-8" style="gap:11px;">
            <img src="assets/logo.jpg" alt="Logo Ahlou Suna" class="brand-avatar-sm" />
            <div>
              <div class="eyebrow">Association</div>
              <h2>Ahlou Suna</h2>
            </div>
          </div>
        </div>
        <nav class="sidebar-nav">
          ${navItems.map((i) => `
            <a href="#/${i.key}" class="sidebar-link ${activeSection === i.key ? 'active' : ''}">
              ${i.icon}<span>${i.label}</span>
            </a>
          `).join('')}
        </nav>
        <div class="sidebar-footer">
          <a href="#/settings" class="sidebar-link ${activeSection === 'settings' ? 'active' : ''}">
            ${icons.settings}<span>Paramètres &amp; Journal</span>
          </a>
        </div>
      </aside>

      <main class="main-area" id="view-root"></main>

      ${isModalForm ? '' : `
      <nav class="bottom-nav">
        ${navItems.map((i) => `
          <a href="#/${i.key}" class="bottom-nav-item ${activeSection === i.key ? 'active' : ''}">
            ${i.icon}<span>${i.label}</span>
          </a>
        `).join('')}
      </nav>`}
    </div>
  `;
  return document.getElementById('view-root');
}

async function route() {
  if (!getToken()) {
    renderLogin(appEl, () => navigate('home'));
    return;
  }

  const rawHash = (window.location.hash || '#/home').replace(/^#\/?/, '');
  const [pathPart, queryPart = ''] = rawHash.split('?');
  const path = pathPart || 'home';
  const params = new URLSearchParams(queryPart);
  const viewRoot = renderShell(getActiveSection(path));

  if (path === 'home' || path === '') {
    await renderHome(viewRoot, navigate);
  } else if (path === 'collectes') {
    await renderCollectesList(viewRoot, navigate);
  } else if (/^collectes\/\d+$/.test(path)) {
    await renderCollecteDetail(viewRoot, Number(path.split('/')[1]), navigate);
  } else if (path === 'cotisation/new') {
    await renderCotisationForm(viewRoot, params, navigate);
  } else if (path === 'evenements') {
    await renderEvenementsList(viewRoot, navigate);
  } else if (/^evenements\/\d+$/.test(path)) {
    await renderEvenementDetail(viewRoot, Number(path.split('/')[1]), navigate);
  } else if (path === 'soutien/new') {
    await renderSoutienForm(viewRoot, params, navigate);
  } else if (path === 'membres') {
    await renderMembres(viewRoot, navigate);
  } else if (path === 'settings') {
    await renderSettings(viewRoot, navigate, () => renderLogin(appEl, () => navigate('home')));
  } else {
    navigate('home');
  }
}

window.addEventListener('hashchange', route);
window.addEventListener('auth:expired', () => renderLogin(appEl, () => navigate('home')));
route();
