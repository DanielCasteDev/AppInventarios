from pathlib import Path
import pypdfium2 as pdfium
from pypdf import PdfReader
from PIL import Image, ImageOps, ImageDraw

root=Path(__file__).resolve().parent.parent
pdf=root/'Manual_de_uso_Astroled.pdf'
out=root/'revision'
out.mkdir(exist_ok=True)
reader=PdfReader(pdf)
print('Páginas:',len(reader.pages))
for i,p in enumerate(reader.pages):
    text=p.extract_text() or ''
    print(i+1, len(text), text[:120].replace('\n',' | '))
doc=pdfium.PdfDocument(str(pdf))
thumbs=[]
for i in range(len(doc)):
    img=doc[i].render(scale=1.5).to_pil()
    img.save(out/f'pagina_{i+1:02}.png')
    thumb=Image.new('RGB',(306,420),'#E5EAF2')
    thumb.paste(ImageOps.contain(img,(300,388)),(3,24))
    ImageDraw.Draw(thumb).text((12,6),f'Página {i+1}',fill='black')
    thumbs.append(thumb)
for start in range(0,len(thumbs),8):
    sheet=Image.new('RGB',(1224,840),'white')
    for j,img in enumerate(thumbs[start:start+8]):
        sheet.paste(img,((j%4)*306,(j//4)*420))
    sheet.save(out/f'contacto_{start//8+1}.png')
