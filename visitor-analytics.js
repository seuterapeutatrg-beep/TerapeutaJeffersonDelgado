/* Visitor analytics: opt-in only, public pages only. */
(function () {
  'use strict';
  const own = document.currentScript;
  const id = own && own.dataset.measurement;
  if (!id || !/^G-[A-Z0-9]+$/.test(id)) return;
  const key = 'site-analytics-consent-v1';
  const allowed = new Set(['/', '/index.html', '/en.html', '/blog.html', '/blog-en.html', '/terapias-integrativas.html', '/terapias-integrativas', '/en', '/blog', '/blog-en']);
  if (!allowed.has(location.pathname)) return;
  function read() { try { return localStorage.getItem(key); } catch (_) { return null; } }
  function save(value) { try { localStorage.setItem(key, value); } catch (_) {} }
  let choice = read(), started = false;
  const isEnglish = () => document.documentElement.lang.toLowerCase().startsWith('en') || new URLSearchParams(location.search).get('lang') === 'en';
  const css = document.createElement('style');
  css.textContent = '#visitor-consent{position:fixed;z-index:4900;bottom:18px;left:18px;width:min(370px,calc(100vw - 36px));box-sizing:border-box;padding:17px;background:#fff;color:#182c41;border:1px solid #cbd5e1;border-radius:12px;box-shadow:0 8px 35px #0003;font:14px/1.5 system-ui,sans-serif;text-align:left}#visitor-consent[hidden]{display:none}#visitor-consent p{margin:6px 0 10px;color:inherit;font:inherit}#visitor-consent a{color:#174a81;text-decoration:underline}#visitor-consent .vc-actions{display:flex;gap:8px;margin:12px 0 0}#visitor-consent button{flex:1;padding:10px 8px;background:#164472;color:#fff;border:1px solid #164472;border-radius:6px;font:600 13px system-ui;cursor:pointer;min-height:40px}#visitor-consent button:focus-visible,#visitor-settings:focus-visible{outline:3px solid #e5a845;outline-offset:2px}#visitor-settings{display:block;margin:12px auto;border:0;background:transparent;color:inherit;text-decoration:underline;font:13px system-ui;cursor:pointer;padding:8px}';
  document.head.appendChild(css);
  const panel = document.createElement('section');
  panel.id = 'visitor-consent'; panel.hidden = true;
  panel.setAttribute('role','region'); panel.setAttribute('aria-label','Preferências de cookies');
  panel.innerHTML = '<strong data-vc="title"></strong><p data-vc="desc"></p><a href="https://policies.google.com/technologies/partner-sites" target="_blank" rel="noopener noreferrer" data-vc="link"></a><div class="vc-actions"><button type="button" data-vc="reject"></button><button type="button" data-vc="accept"></button></div>';
  document.body.appendChild(panel);
  const settings = document.createElement('button');
  settings.type = 'button'; settings.id = 'visitor-settings';
  document.body.appendChild(settings);
  function render() {
    const en = isEnglish();
    const copy = en ? {
      title:'Analytics cookies', desc:'With your permission, Google Analytics measures visits, approximate location and device type. We do not send form answers or clinical records. You can change your choice at any time below.',
      link:'How Google processes data', reject:'Reject', accept:'Accept', settings:'Analytics cookie settings'
    } : {
      title:'Cookies de estatísticas', desc:'Com sua autorização, o Google Analytics mede visitas, localização aproximada e tipo de dispositivo. Não enviamos respostas de formulários nem registros clínicos. Você tem a opção de mudar sua escolha a qualquer momento.',
      link:'Como o Google trata os dados', reject:'Recusar', accept:'Aceitar', settings:'Preferências de cookies'
    };
    for (const name of ['title','desc','link','reject','accept']) panel.querySelector('[data-vc="'+name+'"]').textContent = copy[name];
    settings.textContent = copy.settings;
    panel.setAttribute('aria-label',copy.title);
  }
  function enable() {
    if (started || choice !== 'accepted') return;
    started = true;
    window['ga-disable-'+id] = false;
    window.dataLayer = window.dataLayer || [];
    window.gtag = window.gtag || function(){window.dataLayer.push(arguments);};
    const gtag = window.gtag;
    const page = location.origin + location.pathname;
    let ref = '';
    try { if (document.referrer) ref = new URL(document.referrer).origin; } catch (_) {}
    gtag('consent','default',{analytics_storage:'granted',ad_storage:'denied',ad_user_data:'denied',ad_personalization:'denied'});
    gtag('set',{send_page_view:false,page_location:page,page_referrer:ref,page_title:location.pathname,allow_google_signals:false,allow_ad_personalization_signals:false});
    gtag('js', new Date());
    gtag('config',id,{send_page_view:false,allow_google_signals:false,allow_ad_personalization_signals:false,page_location:page,page_referrer:ref,page_title:location.pathname});
    gtag('event','page_view',{send_to:id,page_location:page,page_referrer:ref,page_title:location.pathname});
    const script = document.createElement('script');
    script.async = true; script.referrerPolicy = 'no-referrer';
    script.src = 'https://www.googletagmanager.com/gtag/js?id='+encodeURIComponent(id);
    document.head.appendChild(script);
  }
  function removeCookies() {
    const domains = ['', location.hostname, location.hostname.replace(/^www\./,'')];
    for (const item of document.cookie.split(';')) {
      const name = item.split('=')[0].trim();
      if (name === '_ga' || name.startsWith('_ga_')) for (const domain of domains)
        document.cookie = name+'=; Max-Age=0; Path=/; SameSite=Lax'+(domain?'; Domain='+domain:'');
    }
  }
  function setChoice(value) {
    choice = value; save(value); panel.hidden = true;
    if (value === 'accepted') enable();
    else {
      window['ga-disable-'+id] = true;
      removeCookies();
      if (started) location.reload();
    }
    settings.focus({preventScroll:true});
  }
  panel.querySelector('[data-vc="accept"]').addEventListener('click',()=>setChoice('accepted'));
  panel.querySelector('[data-vc="reject"]').addEventListener('click',()=>setChoice('rejected'));
  settings.addEventListener('click',()=>{render();panel.hidden=false;panel.querySelector('button').focus({preventScroll:true});});
  render();
  if (choice === 'accepted') enable();
  else if (choice !== 'rejected') panel.hidden = false;
  if (typeof MutationObserver !== 'undefined') new MutationObserver(render).observe(document.documentElement,{attributes:true,attributeFilter:['lang']});
})();