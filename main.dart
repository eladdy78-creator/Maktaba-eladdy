
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

// ============================================================
// مكتبة العدي - تطبيق أندرويد كامل
// المتجر + لوحة المدير + التسيير + المشرف العام
// يعمل بدون إنترنت - البيانات محفوظة في الهاتف
// عدّل أي شيء من داخل التطبيق عبر "المشرف العام"
// ============================================================

void main() => runApp(const AladdyApp());

class Settings {
  String storeAr = 'مكتبة العدي';
  String storeFr = 'Librairie Aladdy';
  String storeEn = 'Aladdy Library';
  double fontSize = 16;
  Color bgColor = const Color(0xFFF4FBF8);
  Color textColor = const Color(0xFF263238);
  String logoEmoji = '📚';
  String gmail = '';
  String whatsapp = '212600000000';
  String phone = '';
  String address = 'الرشيدية، المغرب';
  String hours = '9:00 - 21:00';
  Color mainColor = const Color(0xFF00A676);
  Color accentColor = const Color(0xFFFF8A00);
  String currency = 'د.م.';
  String reminderAr = 'السلام عليكم، نذكركم بأن لديكم دين مستحق في مكتبة العدي.';
  String reminderEn = 'Hello, we remind you of your debt at Aladdy Library.';
  String reminderFr = 'Bonjour, nous vous rappelons votre dette a la Librairie Aladdy.';
  List<String> categories=['كتب','إلكترونيات','أدوات مدرسية','لوازم مكتب'];
  String facebook='',tiktok='',instagram='',youtube='',telegram='',website='';
  Map<String,String> catIcons = {'كتب':'📚','إلكترونيات':'📱','أدوات مدرسية':'🎒','لوازم مكتب':'🗂️'};
  Map<String,dynamic> toJson()=>{'storeAr':storeAr,'storeFr':storeFr,'logoEmoji':logoEmoji,'gmail':gmail,'whatsapp':whatsapp,'phone':phone,'address':address,'hours':hours,'currency':currency,'reminderAr':reminderAr,'reminderFr':reminderFr,'catIcons':catIcons,'storeEn':storeEn,'reminderEn':reminderEn,'fontSize':fontSize,'mainColor':mainColor.value,'accentColor':accentColor.value,'bgColor':bgColor.value,'textColor':textColor.value,'categories':categories,'facebook':facebook,'tiktok':tiktok,'instagram':instagram,'youtube':youtube,'telegram':telegram,'website':website};
  static Settings fromJson(Map<String,dynamic> j){ var s=Settings(); s.storeAr=j['storeAr']??s.storeAr; s.storeFr=j['storeFr']??s.storeFr; s.logoEmoji=j['logoEmoji']??s.logoEmoji; s.gmail=j['gmail']??''; s.whatsapp=j['whatsapp']??s.whatsapp; s.phone=j['phone']??''; s.address=j['address']??s.address; s.hours=j['hours']??s.hours; s.currency=j['currency']??'د.م.'; s.reminderAr=j['reminderAr']??s.reminderAr; s.reminderFr=j['reminderFr']??s.reminderFr; s.storeEn=j['storeEn']??s.storeEn; s.reminderEn=j['reminderEn']??s.reminderEn; s.fontSize=(j['fontSize'] as num?)?.toDouble()??16; if(j['mainColor']!=null)s.mainColor=Color(j['mainColor']); if(j['accentColor']!=null)s.accentColor=Color(j['accentColor']); if(j['bgColor']!=null)s.bgColor=Color(j['bgColor']); if(j['textColor']!=null)s.textColor=Color(j['textColor']); if(j['categories']!=null)s.categories=List<String>.from(j['categories']); s.facebook=j['facebook']??''; s.tiktok=j['tiktok']??''; s.instagram=j['instagram']??''; s.youtube=j['youtube']??''; s.telegram=j['telegram']??''; s.website=j['website']??''; if(j['catIcons']!=null) s.catIcons=Map<String,String>.from(j['catIcons']); return s; }
}

class Product {
  String id, nameAr, nameFr, nameEn, cat, descAr, descFr, descEn, icon;
  double price; int stock; bool available;
  Product({required this.id, required this.nameAr, required this.nameFr, required this.cat, required this.price, this.stock=20, this.available=true, this.nameEn='', this.descAr='', this.descFr='', this.descEn='', this.icon='📦'});
  Map<String,dynamic> toJson()=>{'id':id,'nameAr':nameAr,'nameFr':nameFr,'cat':cat,'price':price,'stock':stock,'available':available,'descAr':descAr,'descFr':descFr,'nameEn':nameEn,'descEn':descEn,'icon':icon};
  static Product fromJson(Map<String,dynamic> j)=>Product(id:j['id'],nameAr:j['nameAr'],nameFr:j['nameFr'],cat:j['cat'],price:(j['price'] as num).toDouble(),stock:j['stock']??20,available:j['available']??true,descAr:j['descAr']??'',descFr:j['descFr']??'',nameEn:j['nameEn']??'',descEn:j['descEn']??'',icon:j['icon']??'📦');
}
class Customer { String id,name,phone,address; double debt; Customer({required this.id,required this.name,required this.phone,this.address='',this.debt=0}); Map<String,dynamic> toJson()=>{'id':id,'name':name,'phone':phone,'address':address,'debt':debt}; static Customer fromJson(Map<String,dynamic> j)=>Customer(id:j['id'],name:j['name'],phone:j['phone'],address:j['address']??'',debt:(j['debt'] as num?)?.toDouble()??0); }
class Tx { String id,type,cat,desc,date; double amount; Tx({required this.id,required this.type,required this.cat,required this.desc,required this.amount,required this.date}); Map<String,dynamic> toJson()=>{'id':id,'type':type,'cat':cat,'desc':desc,'amount':amount,'date':date}; static Tx fromJson(Map<String,dynamic> j)=>Tx(id:j['id'],type:j['type'],cat:j['cat'],desc:j['desc'],amount:(j['amount'] as num).toDouble(),date:j['date']); }

List<Product> defaultProducts()=>[
  Product(id:'1',nameAr:'رواية - قواعد العشق الأربعون',nameFr:'Roman - Les Quarante Regles de l Amour',nameEn:'Novel - The Forty Rules of Love',cat:'كتب',price:85,icon:'📖',descAr:'رواية مشهورة',descFr:'Roman celebre'),
  Product(id:'2',nameAr:'دفتر 200 ورقة',nameFr:'Cahier 200 pages',nameEn:'Notebook 200 pages',cat:'أدوات مدرسية',price:25,icon:'📓'),
  Product(id:'3',nameAr:'سماعات بلوتوث',nameFr:'Ecouteurs Bluetooth',nameEn:'Bluetooth earbuds',cat:'إلكترونيات',price:199,icon:'🎧'),
  Product(id:'4',nameAr:'حقيبة مدرسية',nameFr:'Sac scolaire',nameEn:'School bag',cat:'أدوات مدرسية',price:249,icon:'🎒'),
  Product(id:'5',nameAr:'ورق طباعة A4',nameFr:'Papier A4',nameEn:'A4 printing paper',cat:'لوازم مكتب',price:65,icon:'📄'),
  Product(id:'6',nameAr:'شاحن سريع',nameFr:'Chargeur rapide',nameEn:'Fast charger',cat:'إلكترونيات',price:129,icon:'🔌'),
  Product(id:'7',nameAr:'آلة حاسبة علمية',nameFr:'Calculatrice scientifique',nameEn:'Scientific calculator',cat:'أدوات مدرسية',price:180,icon:'🧮'),
  Product(id:'8',nameAr:'ملفات بلاستيكية',nameFr:'Chemises plastique',nameEn:'Plastic folders',cat:'لوازم مكتب',price:15,icon:'🗂️'),
  Product(id:'9',nameAr:'باور بانك 10000',nameFr:'Batterie externe 10000',nameEn:'Power bank 10000',cat:'إلكترونيات',price:179,icon:'🔋'),
  Product(id:'10',nameAr:'علبة ألوان 24',nameFr:'Boite de couleurs 24',nameEn:'Color box 24',cat:'أدوات مدرسية',price:45,icon:'🎨'),
  Product(id:'11',nameAr:'كتاب تعلم الفرنسية',nameFr:'Livre pour apprendre le francais',nameEn:'Learn French book',cat:'كتب',price:60,icon:'📘'),
  Product(id:'12',nameAr:'دباسة',nameFr:'Agrafeuse',nameEn:'Stapler',cat:'لوازم مكتب',price:39,icon:'📎'),
];

class AladdyApp extends StatefulWidget { const AladdyApp({super.key}); @override State<AladdyApp> createState()=>_AladdyAppState(); }
class _AladdyAppState extends State<AladdyApp> {
  int lang=0; bool get isFr=>lang==1;
  Settings settings=Settings();
  List<Product> products=defaultProducts();
  List<Customer> customers=[Customer(id:'c1',name:'أحمد بنعيسى',phone:'212611223344',debt:450),Customer(id:'c2',name:'فاطمة الزهراء',phone:'212622334455',debt:0),Customer(id:'c3',name:'يوسف العمري',phone:'212633445566',debt:320)];
  List<Tx> txs=[Tx(id:'t1',type:'income',cat:'مبيعات',desc:'بيع كتب وأدوات',amount:1250,date:'2026-12-19'),Tx(id:'t2',type:'expense',cat:'شراء بضاعة',desc:'شراء دفاتر وأقلام',amount:800,date:'2026-12-18')];
  Map<String,int> cart={}; Set<String> fav={}; int tab=0; String search=''; String filterCat='الكل';

  @override void initState(){ super.initState(); _load(); }
  Future<void> _load() async { final p=await SharedPreferences.getInstance(); lang=p.getInt('lang')??0; if(p.getString('settings')!=null) settings=Settings.fromJson(jsonDecode(p.getString('settings')!)); if(p.getString('products')!=null) products=(jsonDecode(p.getString('products')!) as List).map((e)=>Product.fromJson(e)).toList(); if(p.getString('customers')!=null) customers=(jsonDecode(p.getString('customers')!) as List).map((e)=>Customer.fromJson(e)).toList(); if(p.getString('txs')!=null) txs=(jsonDecode(p.getString('txs')!) as List).map((e)=>Tx.fromJson(e)).toList(); setState((){}); }
  Future<void> _save() async { final p=await SharedPreferences.getInstance(); await p.setInt('lang',lang); await p.setString('settings',jsonEncode(settings.toJson())); await p.setString('products',jsonEncode(products.map((e)=>e.toJson()).toList())); await p.setString('customers',jsonEncode(customers.map((e)=>e.toJson()).toList())); await p.setString('txs',jsonEncode(txs.map((e)=>e.toJson()).toList())); }
  String tr(String ar,String fr,[String? en])=> lang==0?ar:(lang==1?fr:(en??fr));
  String pName(Product p)=> lang==0?p.nameAr:(lang==1?p.nameFr:(p.nameEn.isEmpty?p.nameFr:p.nameEn));
  String pDesc(Product p)=> lang==0?p.descAr:(lang==1?p.descFr:(p.descEn.isEmpty?p.descFr:p.descEn));
  String get cur=> lang==0?settings.currency:'DH';
  String catTr(String c)=> {'الكل':tr('الكل','Tout','All'),'كتب':tr('كتب','Livres','Books'),'إلكترونيات':tr('إلكترونيات','Electronique','Electronics'),'أدوات مدرسية':tr('أدوات مدرسية','Fournitures scolaires','School supplies'),'لوازم مكتب':tr('لوازم مكتب','Bureau','Office supplies'),'مبيعات':tr('مبيعات','Ventes','Sales'),'شراء بضاعة':tr('شراء بضاعة','Achat marchandise','Goods purchase'),'عام':tr('عام','General','General')}[c]??c;
  Color catColor(String c)=> {'كتب':const Color(0xFF7C4DFF),'إلكترونيات':const Color(0xFF0091EA),'أدوات مدرسية':const Color(0xFFFF6D00),'لوازم مكتب':const Color(0xFF00BFA5)}[c]??settings.mainColor;
  String txDesc(Tx t)=> {'بيع كتب وأدوات':tr('بيع كتب وأدوات','Vente livres et fournitures','Sale of books and supplies'),'شراء دفاتر وأقلام':tr('شراء دفاتر وأقلام','Achat cahiers et stylos','Purchase of notebooks and pens'),'بيع من المتجر':tr('بيع من المتجر','Vente boutique','Store sale')}[t.desc]??t.desc;
  double get income=>txs.where((e)=>e.type=='income').fold(0,(a,b)=>a+b.amount);
  double get expense=>txs.where((e)=>e.type=='expense').fold(0,(a,b)=>a+b.amount);
  double get totalDebt=>customers.fold(0,(a,b)=>a+b.debt);
  double get cartTotal=>cart.entries.fold(0,(a,e){ final pr=products.firstWhere((x)=>x.id==e.key,orElse:()=>products[0]); return a+pr.price*e.value; });

  void toast(String m)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(m,textDirection:lang==0?TextDirection.rtl:TextDirection.ltr)));

  Future<void> checkout(bool isDebt) async {
    if(cart.isEmpty) return;
    if(isDebt){
      if(customers.isEmpty){ toast(tr('أضف زبونا أولا','Ajoutez un client','Add a customer first')); return; }
      Customer? chosen=customers[0];
      await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('اختر الزبون المدين','Choisir le client','Choose the debtor customer')),content:DropdownButton<Customer>(value:chosen,items:customers.map((x)=>DropdownMenuItem(value:x,child:Text(x.name))).toList(),onChanged:(v){chosen=v; (c as Element).markNeedsBuild();}),actions:[TextButton(onPressed:(){Navigator.pop(c);},child:Text(tr('تأكيد','Confirmer','Confirm')))]));
      if(chosen!=null){ chosen!.debt+=cartTotal; }
    } else {
      txs.insert(0,Tx(id:DateTime.now().toString(),type:'income',cat:'مبيعات',desc:'بيع من المتجر',amount:cartTotal,date:'2026-12-19'));
    }
    cart.clear(); await _save(); setState((){}); toast(tr('تم إتمام الطلب بنجاح','Commande terminee','Order completed successfully'));
  }

  Future<void> openWhats(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${tr('المبلغ:','Montant:','Amount:')} ${c.debt} ${cur}'); final uri=Uri.parse('https://wa.me/${c.phone}?text=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> openSms(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${c.debt} ${cur}'); final uri=Uri.parse('sms:${c.phone}?body=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> backupGmail() async { final summary='${tr('مكتبة العدي - نسخة احتياطية','Librairie Aladdy - Sauvegarde','Aladdy Library - Backup')}\n${tr('المنتجات','Produits','Products')}: ${products.length}\n${tr('الزبناء','Clients','Customers')}: ${customers.length}\n${tr('الديون','Dettes','Debts')}: $totalDebt\n${tr('المداخيل','Revenus','Income')}: $income\n${tr('المصاريف','Depenses','Expenses')}: $expense\n${tr('المنتجات','Produits','Products')}: ${products.map((e)=>'${pName(e)} - ${e.price}').join(', ')}\n${tr('الزبناء','Clients','Customers')}: ${customers.map((e)=>'${e.name} - ${e.debt}').join(', ')}'; final uri=Uri.parse('https://mail.google.com/mail/?view=cm&fs=1&to=${settings.gmail}&su=${Uri.encodeComponent(tr('نسخة احتياطية - مكتبة العدي','Sauvegarde - Librairie Aladdy','Backup - Aladdy Library'))}&body=${Uri.encodeComponent(summary)}'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); else toast(tr('أدخل Gmail في المشرف العام أولا','Entrez Gmail dans Admin','Enter Gmail in Super Admin first')); }

  @override Widget build(BuildContext context){
    return Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr, child: MaterialApp(
      debugShowCheckedModeBanner:false,
      title: lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn),
      theme: ThemeData(primaryColor:settings.mainColor,scaffoldBackgroundColor:settings.bgColor,colorScheme:ColorScheme.fromSeed(seedColor:settings.mainColor,brightness:Brightness.light),useMaterial3:true,textTheme:TextTheme(bodyMedium:TextStyle(fontSize:settings.fontSize,color:settings.textColor),bodyLarge:TextStyle(fontSize:settings.fontSize+2,color:settings.textColor),titleMedium:TextStyle(color:settings.textColor),titleLarge:TextStyle(color:settings.textColor),labelLarge:TextStyle(color:settings.textColor)),
        cardTheme:CardTheme(color:Colors.white,elevation:2,shadowColor:Colors.black12,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18))),
        elevatedButtonTheme:ElevatedButtonThemeData(style:ElevatedButton.styleFrom(backgroundColor:settings.mainColor,foregroundColor:Colors.white,elevation:0,padding:const EdgeInsets.symmetric(horizontal:18,vertical:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),textStyle:const TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
        inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)),
        chipTheme:ChipThemeData(backgroundColor:Colors.white,selectedColor:settings.accentColor,labelStyle:TextStyle(fontWeight:FontWeight.bold,color:settings.textColor),secondaryLabelStyle:const TextStyle(fontWeight:FontWeight.bold,color:Colors.white),checkmarkColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),side:BorderSide.none))),
      home: Scaffold(
        appBar: AppBar(elevation:0,backgroundColor:settings.mainColor,foregroundColor:Colors.white,flexibleSpace:Container(decoration:BoxDecoration(gradient:LinearGradient(colors:[settings.mainColor,const Color(0xFF00B4DB)],begin:Alignment.centerRight,end:Alignment.centerLeft))),title:Row(children:[Text(settings.logoEmoji,style:const TextStyle(fontSize:26)),const SizedBox(width:8),Text(lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn))]),actions:[
          TextButton(onPressed:(){setState(()=>lang=(lang+1)%3); _save();},child:Text(lang==0?'FR':(lang==1?'EN':'عربي'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
          IconButton(icon:const Icon(Icons.admin_panel_settings),tooltip:tr('المشرف العام','Super Admin','Super Admin'),onPressed:()=>_openAdmin()),
          IconButton(icon:const Icon(Icons.cloud_upload),tooltip:tr('نسخ احتياطي Gmail','Sauvegarde Gmail','Gmail backup'),onPressed:backupGmail),
        ]),
        body: [ _store(), _adminProducts(), _manage(), _adminSettings() ][tab],
        bottomNavigationBar: BottomNavigationBar(currentIndex:tab,onTap:(i)=>setState(()=>tab=i),backgroundColor:Colors.white,elevation:8,selectedItemColor:settings.accentColor,unselectedItemColor:const Color(0xFF607D8B),selectedLabelStyle:const TextStyle(fontWeight:FontWeight.bold,fontSize:13),type:BottomNavigationBarType.fixed,items:[
          BottomNavigationBarItem(icon:const Icon(Icons.store),label:tr('المتجر','Boutique','Store')),
          BottomNavigationBarItem(icon:const Icon(Icons.inventory),label:tr('لوحة المدير','Admin','Manager')),
          BottomNavigationBarItem(icon:const Icon(Icons.account_balance_wallet),label:tr('التسيير','Gestion','Management')),
          BottomNavigationBarItem(icon:const Icon(Icons.settings),label:tr('المشرف العام','Super Admin','Super Admin')),
        ]),
        floatingActionButton: tab==0?FloatingActionButton.extended(backgroundColor:settings.accentColor,onPressed:()=>_openCart(),icon:const Icon(Icons.shopping_cart),label:Text('${tr('السلة','Panier','Cart')} • ${cartTotal.toStringAsFixed(0)} ${cur}')):null,
      ),
    )); 
  }

  Widget _store(){
    var list=products.where((p)=>p.available).toList();
    if(filterCat!='الكل') list=list.where((p)=>p.cat==filterCat).toList();
    if(search.isNotEmpty) list=list.where((p)=>p.nameAr.contains(search)||p.nameFr.toLowerCase().contains(search.toLowerCase())).toList();
    return Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:TextField(decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('ابحث عن كتاب أو منتج...','Rechercher un produit...','Search for a book or product...'),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))),onChanged:(v)=>setState(()=>search=v))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[Expanded(child:ElevatedButton.icon(onPressed:()=>shareCampaign(null),icon:const Icon(Icons.share),label:Text(tr('مشاركة / حملة المتجر','Partager la boutique','Share store campaign')))),const SizedBox(width:8),IconButton(icon:const Icon(Icons.facebook,color:Color(0xFF1877F2)),tooltip:'Facebook',onPressed:()=>openLink(settings.facebook)),IconButton(icon:const Icon(Icons.music_note),tooltip:'TikTok',onPressed:()=>openLink(settings.tiktok)),IconButton(icon:const Icon(Icons.camera_alt,color:Color(0xFFE1306C)),tooltip:'Instagram',onPressed:()=>openLink(settings.instagram))])),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:['الكل',...settings.categories].map((c)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(catTr(c),style:TextStyle(color:filterCat==c?Colors.white:settings.textColor,fontWeight:FontWeight.bold)),selected:filterCat==c,onSelected:(_)=>setState(()=>filterCat=c)))).toList())),
      Expanded(child:GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:0.82,crossAxisSpacing:10,mainAxisSpacing:10),itemCount:list.length,itemBuilder:(c,i){ final p=list[i]; return Card(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:InkWell(onTap:()=>_productDetails(p),child:Padding(padding:const EdgeInsets.all(10),child:Column(children:[Container(width:72,height:72,decoration:BoxDecoration(color:catColor(p.cat).withOpacity(0.15),shape:BoxShape.circle),child:Center(child:Text(p.icon,style:const TextStyle(fontSize:38)))),const SizedBox(height:8),Text(pName(p),textAlign:TextAlign.center,maxLines:2,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),const Spacer(),Text('${p.price} ${cur}',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:settings.accentColor)),const SizedBox(height:6),SizedBox(width:double.infinity,child:ElevatedButton(onPressed:(){setState(()=>cart[p.id]=(cart[p.id]??0)+1); _save(); toast(tr('أضيف للسلة','Ajoute au panier','Added to cart'));},child:Text(tr('أضف للسلة','Ajouter','Addtocart'))))])))); })),
    ]);
  }
  void _productDetails(Product p){ showDialog(context:context,builder:(c)=>AlertDialog(title:Text(pName(p)),content:Column(mainAxisSize:MainAxisSize.min,children:[Text(p.icon,style:const TextStyle(fontSize:50)),Text('${p.price} ${cur}'),Text(pDesc(p)),Text('${tr('المخزون:','Stock:','Stock:')} ${p.stock}')]),actions:[TextButton.icon(onPressed:()=>shareCampaign(p),icon:const Icon(Icons.share),label:Text(tr('مشاركة','Partager','Share'))),TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إغلاق','Fermer','Close'))),ElevatedButton(onPressed:(){setState(()=>cart[p.id]=(cart[p.id]??0)+1); _save(); Navigator.pop(c);},child:Text(tr('أضف للسلة','Ajouter','Add to cart')))])); }
  void _openCart(){ showModalBottomSheet(context:context,builder:(c)=>StatefulBuilder(builder:(c,setS)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(tr('السلة','Panier','Cart'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),...cart.entries.map((e){ final p=products.firstWhere((x)=>x.id==e.key); return ListTile(title:Text(pName(p)),subtitle:Text('${p.price} x ${e.value}'),trailing:IconButton(icon:const Icon(Icons.delete),onPressed:(){setState(()=>cart.remove(e.key)); setS((){});}));}),Text('${tr('المجموع:','Total:','Total:')} $cartTotal ${cur}',style:const TextStyle(fontWeight:FontWeight.bold)),Row(children:[Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(false);},child:Text(tr('دفع فوري','Paiement','Pay now')))),const SizedBox(width:8),Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(true);},child:Text(tr('دين على زبون','Dette client','Customer debt'))))])])))); }

  Widget _adminProducts(){ return ListView(padding:const EdgeInsets.all(12),children:[ElevatedButton.icon(onPressed:_addProduct,icon:const Icon(Icons.add),label:Text(tr('إضافة منتج جديد','Ajouter un produit','Add new product'))),...products.map((p)=>Card(child:ListTile(leading:Text(p.icon,style:const TextStyle(fontSize:28)),title:Text(pName(p)),subtitle:Text('${catTr(p.cat)} • ${p.price} ${cur} • ${tr('مخزون:','Stock:','Stock:')} ${p.stock}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(icon:const Icon(Icons.edit),onPressed:()=>_editProduct(p)),IconButton(icon:const Icon(Icons.delete,color:Colors.red),onPressed:(){setState(()=>products.remove(p)); _save();})]))))]); }
  Future<void> _addProduct() async { var nAr='',nFr='',nEn='',cat=settings.categories.isEmpty?'عام':settings.categories.first,pr=''; await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('منتج جديد','Nouveau produit','New product')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الاسم بالعربية','Nom AR','Name in Arabic')),onChanged:(v)=>nAr=v),TextField(decoration:InputDecoration(labelText:tr('الاسم بالفرنسية','Nom FR','Name in French')),onChanged:(v)=>nFr=v),TextField(decoration:InputDecoration(labelText:tr('الاسم بالإنجليزية','Nom EN','Name in English')),onChanged:(v)=>nEn=v),DropdownButtonFormField<String>(value:cat,decoration:InputDecoration(labelText:tr('الصنف / المجال','Categorie','Category')),items:settings.categories.map((x)=>DropdownMenuItem(value:x,child:Text(catTr(x)))).toList(),onChanged:(v)=>cat=v??cat),TextField(decoration:InputDecoration(labelText:tr('السعر','Prix','Price')),keyboardType:TextInputType.number,onChanged:(v)=>pr=v)]),actions:[TextButton(onPressed:(){ if(nAr.isNotEmpty){ setState(()=>products.add(Product(id:DateTime.now().toString(),nameAr:nAr,nameFr:nFr.isEmpty?nAr:nFr,nameEn:nEn,cat:cat,price:double.tryParse(pr)??0))); _save(); } Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save')))])); }
  Future<void> _editProduct(Product p) async { var pr=p.price.toString(); await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('تعديل المنتج','Modifier','Edit product')),content:TextField(decoration:InputDecoration(labelText:tr('السعر الجديد','Nouveau prix','New price')),keyboardType:TextInputType.number,controller:TextEditingController(text:pr),onChanged:(v)=>pr=v),actions:[TextButton(onPressed:(){ setState(()=>p.price=double.tryParse(pr)??p.price); _save(); Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save')))])); }

  Widget _manage(){ return ListView(padding:const EdgeInsets.all(14),children:[
    Wrap(spacing:8,runSpacing:8,children:[_stat(tr('المداخيل','Revenus','Income'),income),_stat(tr('المصاريف','Depenses','Expenses'),expense),_stat(tr('الربح','Benefice','Profit'),income-expense),_stat(tr('الديون','Dettes','Debts'),totalDebt)]),
    const SizedBox(height:12),
    ElevatedButton.icon(onPressed:_addTx,icon:const Icon(Icons.add),label:Text(tr('إضافة مدخول / مصروف','Ajouter revenu / depense','Add income / expense'))),
    ElevatedButton.icon(onPressed:_addCustomer,icon:const Icon(Icons.person_add),label:Text(tr('إضافة زبون','Ajouter client','Add customer'))),
    const SizedBox(height:12), Text(tr('الزبناء والديون','Clients et dettes','Customers and debts'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    ...customers.map((c)=>Card(child:ListTile(title:Text(c.name),subtitle:Text('${c.phone} • ${tr('الدين:','Dette:','Debt:')} ${c.debt} ${cur}'),trailing:c.debt>0?Row(mainAxisSize:MainAxisSize.min,children:[IconButton(icon:const Icon(Icons.chat,color:Colors.green),tooltip:'WhatsApp',onPressed:()=>openWhats(c)),IconButton(icon:const Icon(Icons.sms,color:Colors.blue),tooltip:'SMS',onPressed:()=>openSms(c)),IconButton(icon:const Icon(Icons.payments),tooltip:tr('سداد','Paiement','Pay'),onPressed:()=>_payDebt(c))]):null))),
    const SizedBox(height:12), Text(tr('المداخيل والمصاريف','Revenus et depenses','Income and expenses'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    ...txs.map((t)=>ListTile(title:Text(txDesc(t)),subtitle:Text('${catTr(t.cat)} • ${t.date}'),trailing:Text('${t.type=='income'?'+':'-'}${t.amount} ${cur}',style:TextStyle(color:t.type=='income'?Colors.green:Colors.red,fontWeight:FontWeight.bold)))),
  ]); }
  Widget _stat(String l,double v){ final cols=[const Color(0xFF00A676),const Color(0xFFFF5252),const Color(0xFF0091EA),const Color(0xFFFF8A00)]; final c=cols[l.length%4]; return Container(width:160,padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:c,borderRadius:BorderRadius.circular(18)),child:Column(children:[Text(l,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.bold)),const SizedBox(height:6),Text('${v.toStringAsFixed(0)} ${cur}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:20))])); }
  Future<void> _addTx() async { var desc='',amt='',isInc=true; await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('عملية جديدة','Nouvelle operation','New transaction')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الوصف','Description','Description')),onChanged:(v)=>desc=v),TextField(decoration:InputDecoration(labelText:tr('المبلغ','Montant','Amount')),keyboardType:TextInputType.number,onChanged:(v)=>amt=v)]),actions:[TextButton(onPressed:(){ setState(()=>txs.insert(0,Tx(id:DateTime.now().toString(),type:isInc?'income':'expense',cat:'عام',desc:desc,amount:double.tryParse(amt)??0,date:'2026-12-19'))); _save(); Navigator.pop(c);},child:Text(tr('حفظ كمدخول','Enregistrer revenu','Save as income'))),TextButton(onPressed:(){ isInc=false; setState(()=>txs.insert(0,Tx(id:DateTime.now().toString(),type:'expense',cat:'عام',desc:desc,amount:double.tryParse(amt)??0,date:'2026-12-19'))); _save(); Navigator.pop(c);},child:Text(tr('حفظ كمصروف','Enregistrer depense','Save as expense')))])); }
  Future<void> _addCustomer() async { var n='',ph=''; await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('زبون جديد','Nouveau client','New customer')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الاسم','Nom','Name')),onChanged:(v)=>n=v),TextField(decoration:InputDecoration(labelText:tr('الهاتف','Telephone','Phone')),onChanged:(v)=>ph=v)]),actions:[TextButton(onPressed:(){ if(n.isNotEmpty){ setState(()=>customers.add(Customer(id:DateTime.now().toString(),name:n,phone:ph))); _save(); } Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save')))])); }
  Future<void> _payDebt(Customer c) async { var amt=''; await showDialog(context:context,builder:(ctx)=>AlertDialog(title:Text('${tr('سداد دين','Paiement dette','Pay debt')} - ${c.name}'),content:TextField(decoration:InputDecoration(labelText:tr('مبلغ السداد','Montant','Payment amount')),keyboardType:TextInputType.number,onChanged:(v)=>amt=v),actions:[TextButton(onPressed:(){ var v=double.tryParse(amt)??0; setState(()=>c.debt=(c.debt-v).clamp(0,999999)); _save(); Navigator.pop(ctx);},child:Text(tr('تأكيد','Confirmer','Confirm')))])); }

  Widget _adminSettings(){ return ListView(padding:const EdgeInsets.all(14),children:[
    Text(tr('المشرف العام - تعديل كل شيء','Super Admin - Tout modifier','Super Admin - Edit everything'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
    Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Icon(Icons.palette,color:Color(0xFFFF8A00),size:28),const SizedBox(width:8),Text(tr('التحكم في واجهة التطبيق','Interface','App interface'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))]),
      const SizedBox(height:10),Text(tr('اللون الرئيسي','Couleur principale','Main color'),style:const TextStyle(fontWeight:FontWeight.bold)),_swatches(settings.mainColor,(c)=>setState(()=>settings.mainColor=c)),
      Text(tr('لون الأسعار والأزرار','Couleur accent','Accent color'),style:const TextStyle(fontWeight:FontWeight.bold)),_swatches(settings.accentColor,(c)=>setState(()=>settings.accentColor=c)),
      Text(tr('لون الخلفية','Fond','Background'),style:const TextStyle(fontWeight:FontWeight.bold)),_swatches(settings.bgColor,(c)=>setState(()=>settings.bgColor=c),light:true),
      Text(tr('لون الخط','Couleur du texte','Text color'),style:const TextStyle(fontWeight:FontWeight.bold)),_swatches(settings.textColor,(c){setState(()=>settings.textColor=c); _save();}),
      Row(children:[Text(tr('حجم الخط','Taille texte','Font size'),style:const TextStyle(fontWeight:FontWeight.bold)),Expanded(child:Slider(value:settings.fontSize,min:13,max:22,divisions:9,label:settings.fontSize.round().toString(),onChanged:(v)=>setState(()=>settings.fontSize=v)))]),
      Text(tr('شعار التطبيق','Logo','App logo'),style:const TextStyle(fontWeight:FontWeight.bold)),
      Wrap(spacing:8,children:['📚','📖','🎓','✏️','🛒','🏪','⭐','💡'].map((e)=>ChoiceChip(label:Text(e,style:const TextStyle(fontSize:22)),selected:settings.logoEmoji==e,onSelected:(_)=>setState(()=>settings.logoEmoji=e))).toList()),
      const SizedBox(height:8),Text(tr('أيقونات الأصناف','Icones categories','Category icons'),style:const TextStyle(fontWeight:FontWeight.bold)),
      ...settings.catIcons.keys.map((k)=>_field('${catTr(k)} - ${tr('أيقونة','Icone','Icon')}',settings.catIcons[k]!,(v)=>settings.catIcons[k]=v)),
      ElevatedButton.icon(onPressed:(){_save(); toast(tr('تم حفظ الواجهة','Interface enregistree','Interface saved'));},icon:const Icon(Icons.save),label:Text(tr('حفظ الواجهة','Enregistrer interface','Save interface'))),
    ]))),
    Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(tr('الأصناف / المجالات','Categories','Categories / fields'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
      Text(tr('غيّر أي اسم، أو أضف مجالا جديدا. المنتجات تنتقل مع الاسم الجديد.','Renommez ou ajoutez une categorie.','Rename any category or add a new field.')),
      ...settings.categories.asMap().entries.map((e)=>Row(children:[Expanded(child:_field('${tr('صنف','Categorie','Category')} ${e.key+1}',e.value,(v)=>renameCat(e.key,v))),IconButton(icon:const Icon(Icons.delete,color:Colors.red),onPressed:()=>deleteCat(e.key))])),
      ElevatedButton.icon(onPressed:addCat,icon:const Icon(Icons.add),label:Text(tr('إضافة مجال / صنف جديد','Ajouter une categorie','Add new category'))),
    ]))),
    Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(tr('مواقع التواصل للمدير','Reseaux sociaux','Manager social links'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
      _field('Facebook',settings.facebook,(v)=>settings.facebook=v),
      _field('TikTok',settings.tiktok,(v)=>settings.tiktok=v),
      _field('Instagram',settings.instagram,(v)=>settings.instagram=v),
      _field('YouTube',settings.youtube,(v)=>settings.youtube=v),
      _field('Telegram',settings.telegram,(v)=>settings.telegram=v),
      _field(tr('الموقع الإلكتروني','Site web','Website'),settings.website,(v)=>settings.website=v),
      Wrap(spacing:8,children:[ElevatedButton.icon(onPressed:()=>shareCampaign(null),icon:const Icon(Icons.campaign),label:Text(tr('إطلاق حملة المتجر','Campagne boutique','Launch store campaign'))),OutlinedButton(onPressed:()=>openLink(settings.facebook),child:const Text('Facebook')),OutlinedButton(onPressed:()=>openLink(settings.tiktok),child:const Text('TikTok')),OutlinedButton(onPressed:()=>openLink(settings.instagram),child:const Text('Instagram'))]),
    ]))),
    _field(tr('اسم المكتبة بالعربية','Nom AR','Store name AR'),settings.storeAr,(v)=>settings.storeAr=v),
    _field(tr('اسم المكتبة بالفرنسية','Nom FR','Store name FR'),settings.storeFr,(v)=>settings.storeFr=v),
    _field(tr('اسم المكتبة بالإنجليزية','Nom EN','Store name EN'),settings.storeEn,(v)=>settings.storeEn=v),
    _field('Gmail - ${tr('النسخ الاحتياطي','Sauvegarde','Backup')}',settings.gmail,(v)=>settings.gmail=v),
    _field('WhatsApp',settings.whatsapp,(v)=>settings.whatsapp=v),
    _field(tr('الهاتف','Telephone','Phone'),settings.phone,(v)=>settings.phone=v),
    _field(tr('العنوان','Adresse','Address'),settings.address,(v)=>settings.address=v),
    _field(tr('شعار (إيموجي)','Logo emoji','Logo (emoji)'),settings.logoEmoji,(v)=>settings.logoEmoji=v),
    _field(tr('العملة','Devise','Currency'),settings.currency,(v)=>settings.currency=v),
    _field(tr('نص تذكير الدين عربي','Message rappel AR','Debt reminder AR'),settings.reminderAr,(v)=>settings.reminderAr=v),
    _field(tr('نص تذكير الدين فرنسي','Message rappel FR','Debt reminder FR'),settings.reminderFr,(v)=>settings.reminderFr=v),
    _field(tr('نص تذكير الدين إنجليزي','Message rappel EN','Debt reminder EN'),settings.reminderEn,(v)=>settings.reminderEn=v),
    _field(tr('ساعات العمل','Horaires','Opening hours'),settings.hours,(v)=>settings.hours=v),
    const SizedBox(height:8),
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.green.withOpacity(0.1),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('📴 ${tr('بدون إنترنت: مفعّل','Hors ligne: actif','Offline: enabled')}',style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('التطبيق يعمل بدون إنترنت. البيانات محفوظة في الهاتف. عند توفر الإنترنت اضغط نسخ احتياطي عبر Gmail.','L application fonctionne hors ligne. Donnees sauvegardees sur le telephone.','The app works offline. Data is saved on the phone. When online, tap Gmail backup.'))])),
    const SizedBox(height:8),
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.orange.withOpacity(0.1),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('▶️ ${tr('النشر على Google Play','Publication Google Play','Publish on Google Play')}',style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('1- اسم التطبيق ✅  2- الشعار ✅  3- الوصف  4- لقطات شاشة  5- سياسة الخصوصية  6- بريد الدعم','1- Nom ✅ 2- Logo ✅ 3- Description 4- Captures 5- Confidentialite 6- Support','1- App name 2- Logo 3- Description 4- Screenshots 5- Privacy policy 6- Support email'))])),
    const SizedBox(height:12), ElevatedButton(onPressed:(){ _save(); toast(tr('تم حفظ إعدادات المشرف','Parametres enregistres','Admin settings saved'));},child:Text(tr('حفظ كل الإعدادات','Enregistrer tout','Save all settings'))),
  ]); }
  Widget _swatches(Color current, Function(Color) onPick, {bool light=false}) {
    final cols = light
        ? [const Color(0xFFF4FBF8), Colors.white, const Color(0xFFFFF8E1), const Color(0xFFE3F2FD), const Color(0xFFFCE4EC), const Color(0xFFF1F8E9)]
        : [const Color(0xFF00A676), const Color(0xFF0091EA), const Color(0xFF7C4DFF), const Color(0xFFFF8A00), const Color(0xFFFF5252), const Color(0xFF00BFA5), const Color(0xFF1B4D3E), const Color(0xFF263238)];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Wrap(
        spacing: 10,
        children: cols.map((c) => InkWell(
          onTap: () { onPick(c); _save(); },
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: current.value == c.value ? Colors.black : Colors.grey.shade300, width: current.value == c.value ? 3 : 1)),
            child: current.value == c.value ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
          ),
        )).toList(),
      ),
    );
  }
  Widget _field(String label,String init,Function(String) onCh)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(initialValue:init,decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))),onChanged:onCh));
  void renameCat(int i,String v){ v=v.trim(); if(v.isEmpty||settings.categories[i]==v) return; final old=settings.categories[i]; settings.categories[i]=v; for(final p in products) if(p.cat==old) p.cat=v; if(settings.catIcons.containsKey(old)) settings.catIcons[v]=settings.catIcons.remove(old)!; if(filterCat==old) filterCat=v; _save(); }
  void addCat(){ setState(()=>settings.categories.add('${tr('مجال جديد','Nouvelle categorie','New category')} ${settings.categories.length+1}')); _save(); }
  void deleteCat(int i){ if(settings.categories.length<=1) return; setState(()=>settings.categories.removeAt(i)); _save(); }
  Future<void> openLink(String u) async { u=u.trim(); if(u.isEmpty){ toast(tr('أضف الرابط أولا في المشرف العام','Ajoutez le lien','Add the link first in Super Admin')); return; } if(!u.startsWith('http')) u='https://'+u; final uri=Uri.parse(u); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> shareCampaign(Product? p) async {
    final store=lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn);
    final links=[settings.facebook,settings.tiktok,settings.instagram,settings.youtube,settings.website].where((e)=>e.trim().isNotEmpty).join(' \n');
    final text=p==null ? '${settings.logoEmoji} $store\n${tr('زوروا متجرنا','Visitez notre boutique','Visit our store')}\n${settings.address} • ${settings.hours}\nWhatsApp: ${settings.whatsapp}\n$links' : '${settings.logoEmoji} $store\n${p.icon} ${pName(p)}\n${p.price} $cur\n${pDesc(p)}\n${settings.address}\nWhatsApp: ${settings.whatsapp}\n$links';
    if(!mounted) return;
    showModalBottomSheet(context:context,builder:(c)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(tr('مشاركة الحملة','Partager la campagne','Share campaign'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
      SelectableText(text),
      const SizedBox(height:10),
      ElevatedButton.icon(onPressed:()=>openLink('https://www.facebook.com/sharer/sharer.php?u='+Uri.encodeComponent(settings.facebook.isEmpty?settings.website:settings.facebook)+'&quote='+Uri.encodeComponent(text)),icon:const Icon(Icons.facebook),label:const Text('Facebook')),
      ElevatedButton.icon(onPressed:()=>openLink('https://wa.me/?text='+Uri.encodeComponent(text)),icon:const Icon(Icons.chat),label:const Text('WhatsApp')),
      ElevatedButton.icon(onPressed:()=>openLink(settings.tiktok.isEmpty?'https://www.tiktok.com/upload':settings.tiktok),icon:const Icon(Icons.music_note),label:Text(tr('TikTok - انسخ النص أعلاه والصقه','TikTok','TikTok - copy text above'))),
      ElevatedButton.icon(onPressed:()=>openLink(settings.instagram.isEmpty?'https://www.instagram.com':settings.instagram),icon:const Icon(Icons.camera_alt),label:const Text('Instagram')),
    ])));
  }
  void _openAdmin()=>setState(()=>tab=3);
}
