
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
  String logoEmoji = '📚';
  String gmail = '';
  String whatsapp = '212600000000';
  String phone = '';
  String address = 'الرشيدية، المغرب';
  String hours = '9:00 - 21:00';
  Color mainColor = const Color(0xFF1B4D3E);
  Color accentColor = const Color(0xFFC9A227);
  String currency = 'د.م.';
  String reminderAr = 'السلام عليكم، نذكركم بأن لديكم دين مستحق في مكتبة العدي.';
  String reminderFr = 'Bonjour, nous vous rappelons votre dette a la Librairie Aladdy.';
  Map<String,String> catIcons = {'كتب':'📚','إلكترونيات':'📱','أدوات مدرسية':'🎒','لوازم مكتب':'🗂️'};
  Map<String,dynamic> toJson()=>{'storeAr':storeAr,'storeFr':storeFr,'logoEmoji':logoEmoji,'gmail':gmail,'whatsapp':whatsapp,'phone':phone,'address':address,'hours':hours,'currency':currency,'reminderAr':reminderAr,'reminderFr':reminderFr,'catIcons':catIcons};
  static Settings fromJson(Map<String,dynamic> j){ var s=Settings(); s.storeAr=j['storeAr']??s.storeAr; s.storeFr=j['storeFr']??s.storeFr; s.logoEmoji=j['logoEmoji']??s.logoEmoji; s.gmail=j['gmail']??''; s.whatsapp=j['whatsapp']??s.whatsapp; s.phone=j['phone']??''; s.address=j['address']??s.address; s.hours=j['hours']??s.hours; s.currency=j['currency']??'د.م.'; s.reminderAr=j['reminderAr']??s.reminderAr; s.reminderFr=j['reminderFr']??s.reminderFr; if(j['catIcons']!=null) s.catIcons=Map<String,String>.from(j['catIcons']); return s; }
}

class Product {
  String id, nameAr, nameFr, cat, descAr, descFr, icon;
  double price; int stock; bool available;
  Product({required this.id, required this.nameAr, required this.nameFr, required this.cat, required this.price, this.stock=20, this.available=true, this.descAr='', this.descFr='', this.icon='📦'});
  Map<String,dynamic> toJson()=>{'id':id,'nameAr':nameAr,'nameFr':nameFr,'cat':cat,'price':price,'stock':stock,'available':available,'descAr':descAr,'descFr':descFr,'icon':icon};
  static Product fromJson(Map<String,dynamic> j)=>Product(id:j['id'],nameAr:j['nameAr'],nameFr:j['nameFr'],cat:j['cat'],price:(j['price'] as num).toDouble(),stock:j['stock']??20,available:j['available']??true,descAr:j['descAr']??'',descFr:j['descFr']??'',icon:j['icon']??'📦');
}
class Customer { String id,name,phone,address; double debt; Customer({required this.id,required this.name,required this.phone,this.address='',this.debt=0}); Map<String,dynamic> toJson()=>{'id':id,'name':name,'phone':phone,'address':address,'debt':debt}; static Customer fromJson(Map<String,dynamic> j)=>Customer(id:j['id'],name:j['name'],phone:j['phone'],address:j['address']??'',debt:(j['debt'] as num?)?.toDouble()??0); }
class Tx { String id,type,cat,desc,date; double amount; Tx({required this.id,required this.type,required this.cat,required this.desc,required this.amount,required this.date}); Map<String,dynamic> toJson()=>{'id':id,'type':type,'cat':cat,'desc':desc,'amount':amount,'date':date}; static Tx fromJson(Map<String,dynamic> j)=>Tx(id:j['id'],type:j['type'],cat:j['cat'],desc:j['desc'],amount:(j['amount'] as num).toDouble(),date:j['date']); }

List<Product> defaultProducts()=>[
  Product(id:'1',nameAr:'رواية - قواعد العشق الأربعون',nameFr:'Roman - Les Quarante Regles de l Amour',cat:'كتب',price:85,icon:'📖',descAr:'رواية مشهورة',descFr:'Roman celebre'),
  Product(id:'2',nameAr:'دفتر 200 ورقة',nameFr:'Cahier 200 pages',cat:'أدوات مدرسية',price:25,icon:'📓'),
  Product(id:'3',nameAr:'سماعات بلوتوث',nameFr:'Ecouteurs Bluetooth',cat:'إلكترونيات',price:199,icon:'🎧'),
  Product(id:'4',nameAr:'حقيبة مدرسية',nameFr:'Sac scolaire',cat:'أدوات مدرسية',price:249,icon:'🎒'),
  Product(id:'5',nameAr:'ورق طباعة A4',nameFr:'Papier A4',cat:'لوازم مكتب',price:65,icon:'📄'),
  Product(id:'6',nameAr:'شاحن سريع',nameFr:'Chargeur rapide',cat:'إلكترونيات',price:129,icon:'🔌'),
  Product(id:'7',nameAr:'آلة حاسبة علمية',nameFr:'Calculatrice scientifique',cat:'أدوات مدرسية',price:180,icon:'🧮'),
  Product(id:'8',nameAr:'ملفات بلاستيكية',nameFr:'Chemises plastique',cat:'لوازم مكتب',price:15,icon:'🗂️'),
  Product(id:'9',nameAr:'باور بانك 10000',nameFr:'Batterie externe 10000',cat:'إلكترونيات',price:179,icon:'🔋'),
  Product(id:'10',nameAr:'علبة ألوان 24',nameFr:'Boite de couleurs 24',cat:'أدوات مدرسية',price:45,icon:'🎨'),
  Product(id:'11',nameAr:'كتاب تعلم الفرنسية',nameFr:'Livre pour apprendre le francais',cat:'كتب',price:60,icon:'📘'),
  Product(id:'12',nameAr:'دباسة',nameFr:'Agrafeuse',cat:'لوازم مكتب',price:39,icon:'📎'),
];

class AladdyApp extends StatefulWidget { const AladdyApp({super.key}); @override State<AladdyApp> createState()=>_AladdyAppState(); }
class _AladdyAppState extends State<AladdyApp> {
  bool isFr=false;
  Settings settings=Settings();
  List<Product> products=defaultProducts();
  List<Customer> customers=[Customer(id:'c1',name:'أحمد بنعيسى',phone:'212611223344',debt:450),Customer(id:'c2',name:'فاطمة الزهراء',phone:'212622334455',debt:0),Customer(id:'c3',name:'يوسف العمري',phone:'212633445566',debt:320)];
  List<Tx> txs=[Tx(id:'t1',type:'income',cat:'مبيعات',desc:'بيع كتب وأدوات',amount:1250,date:'2026-12-19'),Tx(id:'t2',type:'expense',cat:'شراء بضاعة',desc:'شراء دفاتر وأقلام',amount:800,date:'2026-12-18')];
  Map<String,int> cart={}; Set<String> fav={}; int tab=0; String search=''; String filterCat='الكل';

  @override void initState(){ super.initState(); _load(); }
  Future<void> _load() async { final p=await SharedPreferences.getInstance(); isFr=p.getBool('isFr')??false; if(p.getString('settings')!=null) settings=Settings.fromJson(jsonDecode(p.getString('settings')!)); if(p.getString('products')!=null) products=(jsonDecode(p.getString('products')!) as List).map((e)=>Product.fromJson(e)).toList(); if(p.getString('customers')!=null) customers=(jsonDecode(p.getString('customers')!) as List).map((e)=>Customer.fromJson(e)).toList(); if(p.getString('txs')!=null) txs=(jsonDecode(p.getString('txs')!) as List).map((e)=>Tx.fromJson(e)).toList(); setState((){}); }
  Future<void> _save() async { final p=await SharedPreferences.getInstance(); await p.setBool('isFr',isFr); await p.setString('settings',jsonEncode(settings.toJson())); await p.setString('products',jsonEncode(products.map((e)=>e.toJson()).toList())); await p.setString('customers',jsonEncode(customers.map((e)=>e.toJson()).toList())); await p.setString('txs',jsonEncode(txs.map((e)=>e.toJson()).toList())); }
  String tr(String ar,String fr)=> isFr?fr:ar;
  String get cur=> isFr?'DH':settings.currency;
  String catTr(String c)=> {'الكل':tr('الكل','Tout'),'كتب':tr('كتب','Livres'),'إلكترونيات':tr('إلكترونيات','Electronique'),'أدوات مدرسية':tr('أدوات مدرسية','Fournitures scolaires'),'لوازم مكتب':tr('لوازم مكتب','Bureau'),'مبيعات':tr('مبيعات','Ventes'),'شراء بضاعة':tr('شراء بضاعة','Achat marchandise'),'عام':tr('عام','General')}[c]??c;
  String txDesc(Tx t)=> {'بيع كتب وأدوات':tr('بيع كتب وأدوات','Vente livres et fournitures'),'شراء دفاتر وأقلام':tr('شراء دفاتر وأقلام','Achat cahiers et stylos'),'بيع من المتجر':tr('بيع من المتجر','Vente boutique')}[t.desc]??t.desc;
  double get income=>txs.where((e)=>e.type=='income').fold(0,(a,b)=>a+b.amount);
  double get expense=>txs.where((e)=>e.type=='expense').fold(0,(a,b)=>a+b.amount);
  double get totalDebt=>customers.fold(0,(a,b)=>a+b.debt);
  double get cartTotal=>cart.entries.fold(0,(a,e){ final pr=products.firstWhere((x)=>x.id==e.key,orElse:()=>products[0]); return a+pr.price*e.value; });

  void toast(String m)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(m,direction:isFr?TextDirection.ltr:TextDirection.rtl)));

  Future<void> checkout(bool isDebt) async {
    if(cart.isEmpty) return;
    if(isDebt){
      if(customers.isEmpty){ toast(tr('أضف زبونا أولا','Ajoutez un client')); return; }
      Customer? chosen=customers[0];
      await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('اختر الزبون المدين','Choisir le client')),content:DropdownButton<Customer>(value:chosen,items:customers.map((x)=>DropdownMenuItem(value:x,child:Text(x.name))).toList(),onChanged:(v){chosen=v; (c as Element).markNeedsBuild();}),actions:[TextButton(onPressed:(){Navigator.pop(c);},child:Text(tr('تأكيد','Confirmer')))]));
      if(chosen!=null){ chosen.debt+=cartTotal; }
    } else {
      txs.insert(0,Tx(id:DateTime.now().toString(),type:'income',cat:'مبيعات',desc:'بيع من المتجر',amount:cartTotal,date:'2026-12-19'));
    }
    cart.clear(); await _save(); setState((){}); toast(tr('تم إتمام الطلب بنجاح','Commande terminee'));
  }

  Future<void> openWhats(Customer c) async { final msg=Uri.encodeComponent('${isFr?settings.reminderFr:settings.reminderAr} ${tr('المبلغ:','Montant:')} ${c.debt} ${cur}'); final uri=Uri.parse('https://wa.me/${c.phone}?text=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> openSms(Customer c) async { final msg=Uri.encodeComponent('${isFr?settings.reminderFr:settings.reminderAr} ${c.debt} ${cur}'); final uri=Uri.parse('sms:${c.phone}?body=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> backupGmail() async { final summary='${tr('مكتبة العدي - نسخة احتياطية','Librairie Aladdy - Sauvegarde')}\n${tr('المنتجات','Produits')}: ${products.length}\n${tr('الزبناء','Clients')}: ${customers.length}\n${tr('الديون','Dettes')}: $totalDebt\n${tr('المداخيل','Revenus')}: $income\n${tr('المصاريف','Depenses')}: $expense\n${tr('المنتجات','Produits')}: ${products.map((e)=>'${isFr?e.nameFr:e.nameAr} - ${e.price}').join(', ')}\n${tr('الزبناء','Clients')}: ${customers.map((e)=>'${e.name} - ${e.debt}').join(', ')}'; final uri=Uri.parse('https://mail.google.com/mail/?view=cm&fs=1&to=${settings.gmail}&su=${Uri.encodeComponent(tr('نسخة احتياطية - مكتبة العدي','Sauvegarde - Librairie Aladdy'))}&body=${Uri.encodeComponent(summary)}'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); else toast(tr('أدخل Gmail في المشرف العام أولا','Entrez Gmail dans Admin')); }

  @override Widget build(BuildContext context){
    return Directionality(textDirection:isFr?TextDirection.ltr:TextDirection.rtl, child: MaterialApp(
      debugShowCheckedModeBanner:false,
      title: isFr?'Librairie Aladdy':'مكتبة العدي',
      theme: ThemeData(primaryColor:settings.mainColor,colorScheme:ColorScheme.fromSeed(seedColor:settings.mainColor),useMaterial3:true,fontFamily:null),
      home: Scaffold(
        appBar: AppBar(backgroundColor:settings.mainColor,foregroundColor:Colors.white,title:Row(children:[Text(settings.logoEmoji,style:const TextStyle(fontSize:26)),const SizedBox(width:8),Text(isFr?settings.storeFr:settings.storeAr)]),actions:[
          TextButton(onPressed:(){setState(()=>isFr=!isFr); _save();},child:Text(isFr?'عربي':'FR',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
          IconButton(icon:const Icon(Icons.admin_panel_settings),tooltip:tr('المشرف العام','Super Admin'),onPressed:()=>_openAdmin()),
          IconButton(icon:const Icon(Icons.cloud_upload),tooltip:tr('نسخ احتياطي Gmail','Sauvegarde Gmail'),onPressed:backupGmail),
        ]),
        body: [ _store(), _adminProducts(), _manage(), _adminSettings() ][tab],
        bottomNavigationBar: BottomNavigationBar(currentIndex:tab,onTap:(i)=>setState(()=>tab=i),selectedItemColor:settings.mainColor,unselectedItemColor:Colors.grey,type:BottomNavigationBarType.fixed,items:[
          BottomNavigationBarItem(icon:const Icon(Icons.store),label:tr('المتجر','Boutique')),
          BottomNavigationBarItem(icon:const Icon(Icons.inventory),label:tr('لوحة المدير','Admin')),
          BottomNavigationBarItem(icon:const Icon(Icons.account_balance_wallet),label:tr('التسيير','Gestion')),
          BottomNavigationBarItem(icon:const Icon(Icons.settings),label:tr('المشرف العام','Super Admin')),
        ]),
        floatingActionButton: tab==0?FloatingActionButton.extended(backgroundColor:settings.accentColor,onPressed:()=>_openCart(),icon:const Icon(Icons.shopping_cart),label:Text('${tr('السلة','Panier')} • ${cartTotal.toStringAsFixed(0)} ${cur}')):null,
      ),
    )); 
  }

  Widget _store(){
    var list=products.where((p)=>p.available).toList();
    if(filterCat!='الكل') list=list.where((p)=>p.cat==filterCat).toList();
    if(search.isNotEmpty) list=list.where((p)=>p.nameAr.contains(search)||p.nameFr.toLowerCase().contains(search.toLowerCase())).toList();
    return Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:TextField(decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('ابحث عن كتاب أو منتج...','Rechercher un produit...'),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))),onChanged:(v)=>setState(()=>search=v))),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:['الكل','كتب','إلكترونيات','أدوات مدرسية','لوازم مكتب'].map((c)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(catTr(c)),selected:filterCat==c,onSelected:(_)=>setState(()=>filterCat=c)))).toList())),
      Expanded(child:GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:0.82,crossAxisSpacing:10,mainAxisSpacing:10),itemCount:list.length,itemBuilder:(c,i){ final p=list[i]; return Card(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:InkWell(onTap:()=>_productDetails(p),child:Padding(padding:const EdgeInsets.all(10),child:Column(children:[Text(p.icon,style:const TextStyle(fontSize:40)),const SizedBox(height:6),Text(isFr?p.nameFr:p.nameAr,textAlign:TextAlign.center,maxLines:2),const Spacer(),Text('${p.price} ${cur}',style:TextStyle(fontWeight:FontWeight.bold,color:settings.mainColor)),ElevatedButton(onPressed:(){setState(()=>cart[p.id]=(cart[p.id]??0)+1); _save(); toast(tr('أضيف للسلة','Ajoute au panier'));},child:Text(tr('أضف للسلة','Ajouter')))])))); })),
    ]);
  }
  void _productDetails(Product p){ showDialog(context:context,builder:(c)=>AlertDialog(title:Text(isFr?p.nameFr:p.nameAr),content:Column(mainAxisSize:MainAxisSize.min,children:[Text(p.icon,style:const TextStyle(fontSize:50)),Text('${p.price} ${cur}'),Text(isFr?p.descFr:p.descAr),Text('${tr('المخزون:','Stock:')} ${p.stock}')]),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إغلاق','Fermer'))),ElevatedButton(onPressed:(){setState(()=>cart[p.id]=(cart[p.id]??0)+1); _save(); Navigator.pop(c);},child:Text(tr('أضف للسلة','Ajouter')))])); }
  void _openCart(){ showModalBottomSheet(context:context,builder:(c)=>StatefulBuilder(builder:(c,setS)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(tr('السلة','Panier'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),...cart.entries.map((e){ final p=products.firstWhere((x)=>x.id==e.key); return ListTile(title:Text(isFr?p.nameFr:p.nameAr),subtitle:Text('${p.price} x ${e.value}'),trailing:IconButton(icon:const Icon(Icons.delete),onPressed:(){setState(()=>cart.remove(e.key)); setS((){});}));}),Text('${tr('المجموع:','Total:')} $cartTotal ${cur}',style:const TextStyle(fontWeight:FontWeight.bold)),Row(children:[Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(false);},child:Text(tr('دفع فوري','Paiement')))),const SizedBox(width:8),Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(true);},child:Text(tr('دين على زبون','Dette client'))))])])))); }

  Widget _adminProducts(){ return ListView(padding:const EdgeInsets.all(12),children:[ElevatedButton.icon(onPressed:_addProduct,icon:const Icon(Icons.add),label:Text(tr('إضافة منتج جديد','Ajouter un produit'))),...products.map((p)=>Card(child:ListTile(leading:Text(p.icon,style:const TextStyle(fontSize:28)),title:Text(isFr?p.nameFr:p.nameAr),subtitle:Text('${catTr(p.cat)} • ${p.price} ${cur} • ${tr('مخزون:','Stock:')} ${p.stock}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(icon:const Icon(Icons.edit),onPressed:()=>_editProduct(p)),IconButton(icon:const Icon(Icons.delete,color:Colors.red),onPressed:(){setState(()=>products.remove(p)); _save();})]))))]); }
  Future<void> _addProduct() async { var nAr='',nFr='',cat='كتب',pr=''; await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('منتج جديد','Nouveau produit')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الاسم بالعربية','Nom AR')),onChanged:(v)=>nAr=v),TextField(decoration:InputDecoration(labelText:tr('الاسم بالفرنسية','Nom FR')),onChanged:(v)=>nFr=v),TextField(decoration:InputDecoration(labelText:tr('السعر','Prix')),keyboardType:TextInputType.number,onChanged:(v)=>pr=v)]),actions:[TextButton(onPressed:(){ if(nAr.isNotEmpty){ setState(()=>products.add(Product(id:DateTime.now().toString(),nameAr:nAr,nameFr:nFr.isEmpty?nAr:nFr,cat:cat,price:double.tryParse(pr)??0))); _save(); } Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer')))])); }
  Future<void> _editProduct(Product p) async { var pr=p.price.toString(); await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('تعديل المنتج','Modifier')),content:TextField(decoration:InputDecoration(labelText:tr('السعر الجديد','Nouveau prix')),keyboardType:TextInputType.number,controller:TextEditingController(text:pr),onChanged:(v)=>pr=v),actions:[TextButton(onPressed:(){ setState(()=>p.price=double.tryParse(pr)??p.price); _save(); Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer')))])); }

  Widget _manage(){ return ListView(padding:const EdgeInsets.all(14),children:[
    Wrap(spacing:8,runSpacing:8,children:[_stat(tr('المداخيل','Revenus'),income),_stat(tr('المصاريف','Depenses'),expense),_stat(tr('الربح','Benefice'),income-expense),_stat(tr('الديون','Dettes'),totalDebt)]),
    const SizedBox(height:12),
    ElevatedButton.icon(onPressed:_addTx,icon:const Icon(Icons.add),label:Text(tr('إضافة مدخول / مصروف','Ajouter revenu / depense'))),
    ElevatedButton.icon(onPressed:_addCustomer,icon:const Icon(Icons.person_add),label:Text(tr('إضافة زبون','Ajouter client'))),
    const SizedBox(height:12), Text(tr('الزبناء والديون','Clients et dettes'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    ...customers.map((c)=>Card(child:ListTile(title:Text(c.name),subtitle:Text('${c.phone} • ${tr('الدين:','Dette:')} ${c.debt} ${cur}'),trailing:c.debt>0?Row(mainAxisSize:MainAxisSize.min,children:[IconButton(icon:const Icon(Icons.chat,color:Colors.green),tooltip:'WhatsApp',onPressed:()=>openWhats(c)),IconButton(icon:const Icon(Icons.sms,color:Colors.blue),tooltip:'SMS',onPressed:()=>openSms(c)),IconButton(icon:const Icon(Icons.payments),tooltip:tr('سداد','Paiement'),onPressed:()=>_payDebt(c))]):null))),
    const SizedBox(height:12), Text(tr('المداخيل والمصاريف','Revenus et depenses'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    ...txs.map((t)=>ListTile(title:Text(txDesc(t)),subtitle:Text('${catTr(t.cat)} • ${t.date}'),trailing:Text('${t.type=='income'?'+':'-'}${t.amount} ${cur}',style:TextStyle(color:t.type=='income'?Colors.green:Colors.red,fontWeight:FontWeight.bold)))),
  ]); }
  Widget _stat(String l,double v)=>Container(width:160,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:settings.mainColor.withOpacity(0.08),borderRadius:BorderRadius.circular(14)),child:Column(children:[Text(l),Text('${v.toStringAsFixed(0)} ${cur}',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))]));
  Future<void> _addTx() async { var desc='',amt='',isInc=true; await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('عملية جديدة','Nouvelle operation')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الوصف','Description')),onChanged:(v)=>desc=v),TextField(decoration:InputDecoration(labelText:tr('المبلغ','Montant')),keyboardType:TextInputType.number,onChanged:(v)=>amt=v)]),actions:[TextButton(onPressed:(){ setState(()=>txs.insert(0,Tx(id:DateTime.now().toString(),type:isInc?'income':'expense',cat:'عام',desc:desc,amount:double.tryParse(amt)??0,date:'2026-12-19'))); _save(); Navigator.pop(c);},child:Text(tr('حفظ كمدخول','Enregistrer revenu'))),TextButton(onPressed:(){ isInc=false; setState(()=>txs.insert(0,Tx(id:DateTime.now().toString(),type:'expense',cat:'عام',desc:desc,amount:double.tryParse(amt)??0,date:'2026-12-19'))); _save(); Navigator.pop(c);},child:Text(tr('حفظ كمصروف','Enregistrer depense')))])); }
  Future<void> _addCustomer() async { var n='',ph=''; await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(tr('زبون جديد','Nouveau client')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الاسم','Nom')),onChanged:(v)=>n=v),TextField(decoration:InputDecoration(labelText:tr('الهاتف','Telephone')),onChanged:(v)=>ph=v)]),actions:[TextButton(onPressed:(){ if(n.isNotEmpty){ setState(()=>customers.add(Customer(id:DateTime.now().toString(),name:n,phone:ph))); _save(); } Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer')))])); }
  Future<void> _payDebt(Customer c) async { var amt=''; await showDialog(context:context,builder:(ctx)=>AlertDialog(title:Text('${tr('سداد دين','Paiement dette')} - ${c.name}'),content:TextField(decoration:InputDecoration(labelText:tr('مبلغ السداد','Montant')),keyboardType:TextInputType.number,onChanged:(v)=>amt=v),actions:[TextButton(onPressed:(){ var v=double.tryParse(amt)??0; setState(()=>c.debt=(c.debt-v).clamp(0,999999)); _save(); Navigator.pop(ctx);},child:Text(tr('تأكيد','Confirmer')))])); }

  Widget _adminSettings(){ return ListView(padding:const EdgeInsets.all(14),children:[
    Text(tr('المشرف العام - تعديل كل شيء','Super Admin - Tout modifier'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
    _field(tr('اسم المكتبة بالعربية','Nom AR'),settings.storeAr,(v)=>settings.storeAr=v),
    _field(tr('اسم المكتبة بالفرنسية','Nom FR'),settings.storeFr,(v)=>settings.storeFr=v),
    _field('Gmail - ${tr('النسخ الاحتياطي','Sauvegarde')}',settings.gmail,(v)=>settings.gmail=v),
    _field('WhatsApp',settings.whatsapp,(v)=>settings.whatsapp=v),
    _field(tr('الهاتف','Telephone'),settings.phone,(v)=>settings.phone=v),
    _field(tr('العنوان','Adresse'),settings.address,(v)=>settings.address=v),
    _field(tr('شعار (إيموجي)','Logo emoji'),settings.logoEmoji,(v)=>settings.logoEmoji=v),
    _field(tr('العملة','Devise'),settings.currency,(v)=>settings.currency=v),
    _field(tr('نص تذكير الدين عربي','Message rappel AR'),settings.reminderAr,(v)=>settings.reminderAr=v),
    _field(tr('نص تذكير الدين فرنسي','Message rappel FR'),settings.reminderFr,(v)=>settings.reminderFr=v),
    _field(tr('ساعات العمل','Horaires'),settings.hours,(v)=>settings.hours=v),
    const SizedBox(height:8),
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.green.withOpacity(0.1),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('📴 ${tr('بدون إنترنت: مفعّل','Hors ligne: actif')}',style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('التطبيق يعمل بدون إنترنت. البيانات محفوظة في الهاتف. عند توفر الإنترنت اضغط نسخ احتياطي عبر Gmail.','L application fonctionne hors ligne. Donnees sauvegardees sur le telephone.'))])),
    const SizedBox(height:8),
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.orange.withOpacity(0.1),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('▶️ ${tr('النشر على Google Play','Publication Google Play')}',style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('1- اسم التطبيق ✅  2- الشعار ✅  3- الوصف  4- لقطات شاشة  5- سياسة الخصوصية  6- بريد الدعم','1- Nom ✅ 2- Logo ✅ 3- Description 4- Captures 5- Confidentialite 6- Support'))])),
    const SizedBox(height:12), ElevatedButton(onPressed:(){ _save(); toast(tr('تم حفظ إعدادات المشرف','Parametres enregistres'));},child:Text(tr('حفظ كل الإعدادات','Enregistrer tout'))),
  ]); }
  Widget _field(String label,String init,Function(String) onCh)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(initialValue:init,decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))),onChanged:onCh));
  void _openAdmin()=>setState(()=>tab=3);
}
