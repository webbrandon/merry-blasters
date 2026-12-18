const {app,BrowserWindow,Menu,shell}=require('electron');
const path=require('path');
function create(){
  const w=new BrowserWindow({width:720,height:960,minWidth:360,minHeight:520,backgroundColor:'#11163a',title:'Merry Blasters',
    webPreferences:{contextIsolation:true,sandbox:true}});
  w.loadFile(path.join(__dirname,'index.html'));
  w.webContents.setWindowOpenHandler(({url})=>{shell.openExternal(url);return{action:'deny'}});
}
const isMac=process.platform==='darwin';
Menu.setApplicationMenu(Menu.buildFromTemplate([
  ...(isMac?[{role:'appMenu'}]:[]),
  {label:'View',submenu:[{role:'togglefullscreen'},{role:'resetZoom'}]},
  {role:'windowMenu'}
]));
app.whenReady().then(create);
app.on('window-all-closed',()=>app.quit());
app.on('activate',()=>{if(BrowserWindow.getAllWindows().length===0)create()});
