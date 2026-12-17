const fs = require('fs');
const path = require('path');
const {Document,Packer,Paragraph,TextRun,ImageRun,Table,TableRow,TableCell,WidthType,
  BorderStyle,HeadingLevel,Header,Footer,PageNumber,AlignmentType,ShadingType,
  VerticalAlign,TableLayoutType} = require('docx');
const root=path.resolve(__dirname,'..');
const data=JSON.parse(fs.readFileSync(path.join(__dirname,'contenido.json'),'utf8'));
const blue='1557F6', ink='18243B', gray='546277';
const p=(text,opts={})=>new Paragraph({spacing:{after:140,line:275},children:[new TextRun({text,font:'Arial',size:21,color:ink,...opts.run})],...opts});
const heading=(text,level=HeadingLevel.HEADING_1)=>new Paragraph({text,heading:level,spacing:{before:80,after:220},keepNext:true});
const noBorder={style:BorderStyle.NONE,size:0,color:'FFFFFF'};
const borders={top:noBorder,bottom:noBorder,left:noBorder,right:noBorder,insideHorizontal:noBorder,insideVertical:noBorder};
const image=(file,width,height)=>new Paragraph({spacing:{after:80},alignment:AlignmentType.CENTER,children:[new ImageRun({type:'png',data:fs.readFileSync(file),transformation:{width,height}})]});
const note=text=>new Paragraph({spacing:{before:160,after:120,line:260},shading:{type:ShadingType.CLEAR,fill:'EDF3FF'},indent:{left:120,right:120},children:[new TextRun({text:'RECUERDE  ',bold:true,color:blue,size:18}),new TextRun({text,color:ink,size:19})]});
const children=[];
children.push(p('GUÍA OPERATIVA',{spacing:{before:700,after:300},run:{color:blue,bold:true,size:22}}));
children.push(image(path.resolve(root,'../../assets/images/app_launcher_icon.png'),80,80));
children.push(new Paragraph({alignment:AlignmentType.CENTER,spacing:{before:380,after:180},children:[new TextRun({text:'Inventarios',font:'Arial',size:60,color:ink,bold:true})]}));
children.push(new Paragraph({alignment:AlignmentType.CENTER,spacing:{after:360},children:[new TextRun({text:'Astroled',font:'Arial',size:68,color:blue,bold:true})]}));
children.push(p(data.subtitle,{alignment:AlignmentType.CENTER,run:{size:27,color:gray}}));
children.push(p('Entradas · Salidas · Embalaje · Traslados · Conteos',{alignment:AlignmentType.CENTER,spacing:{before:220,after:420},run:{size:21,color:gray}}));
children.push(p('Instrucciones paso a paso con capturas de pantalla',{alignment:AlignmentType.CENTER,run:{size:23}}));
children.push(p(`${data.edition}  |  ${data.date}`,{alignment:AlignmentType.CENTER,spacing:{before:750,after:200},run:{color:gray,size:20}}));
children.push(p('Material de capacitación para usuarios de la aplicación.',{alignment:AlignmentType.CENTER,run:{size:19,color:gray}}));
for(const [i,page] of data.pages.entries()){
  children.push(new Paragraph({text:`${String(i+1).padStart(2,'0')}  /  ${page.title}`,heading:HeadingLevel.HEADING_1,pageBreakBefore:true,spacing:{after:200}}));
  children.push(p(page.intro,{spacing:{after:240,line:270},run:{color:gray,size:22}}));
  if(page.image){
    const steps=page.steps.map((text,j)=>new Paragraph({spacing:{after:180,line:280},children:[new TextRun({text:`${j+1}. `,bold:true,color:blue,size:23}),new TextRun({text,size:21,color:ink})]}));
    steps.push(note(page.note));
    children.push(new Table({width:{size:10080,type:WidthType.DXA},columnWidths:[5350,4730],layout:TableLayoutType.FIXED,borders,rows:[new TableRow({cantSplit:true,children:[
      new TableCell({width:{size:5350,type:WidthType.DXA},verticalAlign:VerticalAlign.TOP,margins:{top:0,bottom:0,left:0,right:260},children:steps,borders}),
      new TableCell({width:{size:4730,type:WidthType.DXA},verticalAlign:VerticalAlign.TOP,margins:{top:0,bottom:0,left:0,right:0},borders,children:[image(path.join(root,'capturas',page.image),300,652),p(`Figura ${i+1}. ${page.caption}`,{alignment:AlignmentType.CENTER,spacing:{after:50,line:220},run:{color:gray,size:17}}),p('Pantalla de la app · Datos de ejemplo',{alignment:AlignmentType.CENTER,run:{color:gray,size:16}})]})
    ]})]}));
  } else {
    for(const [title,text] of page.sections){children.push(heading(title,HeadingLevel.HEADING_2));children.push(p(text,{run:{size:21},spacing:{after:190,line:280}}));}
  }
}
const doc=new Document({creator:'Astroled',title:'Manual de uso — Inventarios Astroled',subject:'Guía para usuarios de almacén',description:'Manual ilustrado con datos de ejemplo',
  styles:{default:{document:{run:{font:'Arial',size:21,color:ink},paragraph:{spacing:{after:140,line:275}}}},paragraphStyles:[
    {id:'Heading1',name:'heading 1',basedOn:'Normal',next:'Normal',quickFormat:true,run:{font:'Arial',size:34,bold:true,color:blue},paragraph:{spacing:{after:200},keepNext:true}},
    {id:'Heading2',name:'heading 2',basedOn:'Normal',next:'Normal',quickFormat:true,run:{font:'Arial',size:23,bold:true,color:ink},paragraph:{spacing:{before:160,after:90},keepNext:true}}
  ]},
  sections:[{properties:{page:{size:{width:12240,height:15840},margin:{top:900,bottom:850,left:1080,right:1080,header:360,footer:360}}},
    headers:{default:new Header({children:[new Paragraph({spacing:{after:60},border:{bottom:{style:BorderStyle.SINGLE,size:6,color:'DCE5F4'}},children:[new TextRun({text:'ASTROLED  /  INVENTARIOS MÓVILES',font:'Arial',size:17,bold:true,color:gray})]})]})},
    footers:{default:new Footer({children:[new Paragraph({alignment:AlignmentType.RIGHT,children:[new TextRun({text:'Manual de usuario  ·  Edición 1.0     |     ',font:'Arial',size:17,color:gray}),new TextRun({children:[PageNumber.CURRENT],size:17,color:gray})]})]})},children}]
});
Packer.toBuffer(doc).then(buf=>{const out=path.join(root,'Manual_de_uso_Astroled.docx');fs.writeFileSync(out,buf);console.log(out);});
