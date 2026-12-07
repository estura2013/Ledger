window.JSM_SUPABASE_URL = 'https://losumymviyiohoxfwprf.supabase.co';
window.JSM_SUPABASE_ANON_KEY = 'sb_publishable_puP6vtvFDK_4HaAK_ocmbA_HF1_E-hf';

// Responsive desktop/tablet layout overrides. Keep the existing app markup and behavior.
(()=>{
  const style=document.createElement('style');
  style.textContent=`
  @media (min-width:700px){
    .app{max-width:100%;width:100%;min-height:100dvh;margin:0;border:0;border-radius:0;overflow:visible;padding-bottom:24px}
    .top{padding:0 max(28px,calc((100vw - 1440px)/2));border-radius:0}
    .nav{position:sticky;top:68px;bottom:auto;left:auto;transform:none;width:100%;height:auto;min-height:68px;padding:8px max(24px,calc((100vw - 1440px)/2));justify-content:flex-start;gap:12px;border-top:0;border-bottom:1px solid var(--line);border-radius:0}
    .nav button{flex:0 0 auto;min-width:132px;max-width:none;min-height:48px;flex-direction:row;gap:9px;padding:10px 16px;font-size:14px;border:1px solid transparent}
    .nav button span{font-size:21px}
    .nav button.active{border-color:#294269}
    .content{max-width:1440px;margin:0 auto;padding:32px 32px 48px}
    .grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:16px}
    .stat{padding:22px}
    .stat-label{font-size:14px}
    .stat-value{font-size:27px}
    .customer-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}
    .customer-card,.visit-card,.panel{padding:20px}
    .visit-list{gap:14px}
    .fab{right:32px;bottom:32px}
  }
  @media (min-width:1100px){
    .content{padding-left:48px;padding-right:48px}
    .customer-grid{grid-template-columns:repeat(3,minmax(0,1fr))}
    #visit-form{max-width:900px}
    .auth-card,.setup-card{width:min(500px,100%)}
  }
  @media (min-width:700px) and (max-width:1099px){
    .nav{gap:6px;padding-left:16px;padding-right:16px}
    .nav button{min-width:112px;padding:9px 11px;font-size:13px}
    .content{padding:28px 22px 40px}
    .grid{grid-template-columns:repeat(2,minmax(0,1fr))}
    .customer-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
    .fab{right:22px}
  }
  @media (prefers-reduced-motion:reduce){.app *{scroll-behavior:auto!important}}
  `;
  document.head.append(style);
})();
