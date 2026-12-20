
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, SupabaseClient, AuthException, PostgrestException, FileOptions;
import 'package:image_picker/image_picker.dart';

// ===== الاتصال بقاعدة البيانات (Supabase) =====
const kSupabaseUrl = 'https://xchvkulmftsqwkbxhdgu.supabase.co';
const kSupabaseKey = 'sb_publishable_H_iO0U3kp-raulfQCq6JKw_C08zjKOw';
SupabaseClient get sb => Supabase.instance.client;

// ============================================================
// مكتبة العدي - تطبيق أندرويد كامل
// المتجر + لوحة المدير + التسيير + المشرف العام
// يعمل بدون إنترنت - البيانات محفوظة في الهاتف
// عدّل أي شيء من داخل التطبيق عبر "المشرف العام"
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseKey);
  runApp(const AladdyApp());
}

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
  String? imageUrl;
  double price; int stock; bool available;
  Product({required this.id, required this.nameAr, required this.nameFr, required this.cat, required this.price, this.stock=20, this.available=true, this.nameEn='', this.descAr='', this.descFr='', this.descEn='', this.icon='📦', this.imageUrl});
  Map<String,dynamic> toJson()=>{'id':id,'nameAr':nameAr,'nameFr':nameFr,'cat':cat,'price':price,'stock':stock,'available':available,'descAr':descAr,'descFr':descFr,'nameEn':nameEn,'descEn':descEn,'icon':icon,'imageUrl':imageUrl};
  static Product fromJson(Map<String,dynamic> j)=>Product(id:j['id'],nameAr:j['nameAr'],nameFr:j['nameFr'],cat:j['cat'],price:(j['price'] as num).toDouble(),stock:j['stock']??20,available:j['available']??true,descAr:j['descAr']??'',descFr:j['descFr']??'',nameEn:j['nameEn']??'',descEn:j['descEn']??'',icon:j['icon']??'📦',imageUrl:j['imageUrl']);
  static Product fromDb(Map<String,dynamic> j)=>Product(id:j['id'].toString(),nameAr:j['name_ar']??'',nameFr:j['name_fr']??'',nameEn:j['name_en']??'',cat:j['cat']??'',price:(j['price'] as num).toDouble(),stock:(j['stock'] as num?)?.toInt()??0,available:j['available']??true,descAr:j['desc_ar']??'',descFr:j['desc_fr']??'',descEn:j['desc_en']??'',icon:j['icon']??'📦',imageUrl:j['image_url']);
}
class Customer { String id,name,phone,address; double debt; Customer({required this.id,required this.name,required this.phone,this.address='',this.debt=0}); Map<String,dynamic> toJson()=>{'id':id,'name':name,'phone':phone,'address':address,'debt':debt}; static Customer fromJson(Map<String,dynamic> j)=>Customer(id:j['id'],name:j['name'],phone:j['phone'],address:j['address']??'',debt:(j['debt'] as num?)?.toDouble()??0);  static Customer fromDb(Map<String,dynamic> j)=>Customer(id:j['id'].toString(),name:j['name']??'',phone:j['phone']??'',address:j['address']??'',debt:(j['debt'] as num?)?.toDouble()??0); }
class Tx { String id,type,cat,desc,date; double amount; Tx({required this.id,required this.type,required this.cat,required this.desc,required this.amount,required this.date}); Map<String,dynamic> toJson()=>{'id':id,'type':type,'cat':cat,'desc':desc,'amount':amount,'date':date}; static Tx fromJson(Map<String,dynamic> j)=>Tx(id:j['id'],type:j['type'],cat:j['cat'],desc:j['desc'],amount:(j['amount'] as num).toDouble(),date:j['date']);  static Tx fromDb(Map<String,dynamic> j)=>Tx(id:j['id'].toString(),type:j['type'],cat:j['cat']??'عام',desc:j['description']??'',amount:(j['amount'] as num).toDouble(),date:j['tx_date'].toString()); }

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
  List<Product> products=[];
  List<Customer> customers=[];
  List<Tx> txs=[];
  Map<String,int> cart={}; Set<String> fav={}; int tab=0; String search=''; String filterCat='الكل';
  List<Map<String,dynamic>> orders=[];
  String role='guest', userName=''; Timer? _settingsTimer; Future<void> _dbChain=Future.value();
  final navKey=GlobalKey<NavigatorState>(); final msgKey=GlobalKey<ScaffoldMessengerState>();
  BuildContext get ctx=>navKey.currentContext!;
  bool get loggedIn=>sb.auth.currentUser!=null;
  bool get isStaff=>role=='manager'||role=='admin';
  bool get isAdmin=>role=='admin';
  void _enqueue(Future<void> Function() f){ _dbChain=_dbChain.then((_)=>f()).catchError((_){}); }

  @override void initState(){ super.initState(); _load(); _poll=Timer.periodic(const Duration(seconds:45),(_)=>_pollOrders()); }
  @override void dispose(){ _poll?.cancel(); _settingsTimer?.cancel(); super.dispose(); }
  Future<void> _load() async {
    final p=await SharedPreferences.getInstance(); lang=p.getInt('lang')??0;
    if(loggedIn) role=p.getString('c_role')??'customer';
    try{ if(p.getString('c_settings')!=null) settings=Settings.fromJson(jsonDecode(p.getString('c_settings')!)); if(p.getString('c_products')!=null) products=(jsonDecode(p.getString('c_products')!) as List).map((e)=>Product.fromJson(e)).toList(); }catch(_){}
    setState((){});
    await _refresh();
  }
  Future<void> _loadRole() async {
    final u=sb.auth.currentUser;
    if(u==null){ role='guest'; userName=''; }
    else {
      final r=await sb.from('profiles').select('role,full_name').eq('id',u.id).maybeSingle();
      role=(r?['role'] as String?)??'customer'; userName=(r?['full_name'] as String?)??'';
    }
    final p=await SharedPreferences.getInstance(); await p.setString('c_role',role);
  }
  Future<void> _refresh() async {
    try{
      await _loadRole();
      final s=await sb.from('app_settings').select('data').eq('id',1).maybeSingle();
      if(s!=null && s['data'] is Map && (s['data'] as Map).isNotEmpty) settings=Settings.fromJson(Map<String,dynamic>.from(s['data'] as Map));
      final pr=await sb.from('products').select().order('created_at');
      products=(pr as List).map((e)=>Product.fromDb(Map<String,dynamic>.from(e as Map))).toList();
      if(isStaff){
        final cu=await sb.from('customers').select().order('created_at');
        customers=(cu as List).map((e)=>Customer.fromDb(Map<String,dynamic>.from(e as Map))).toList();
        final tx=await sb.from('transactions').select().order('created_at',ascending:false).limit(300);
        txs=(tx as List).map((e)=>Tx.fromDb(Map<String,dynamic>.from(e as Map))).toList();
        final od=await sb.from('orders').select('*, order_items(name,qty,price)').order('created_at',ascending:false).limit(50);
        orders=(od as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
      } else { customers=[]; txs=[]; orders=[]; }
      await _cache();
    }catch(e){ _err(e); }
    if(mounted) setState((){});
  }
  Future<void> _cache() async { try{ final p=await SharedPreferences.getInstance(); await p.setString('c_settings',jsonEncode(settings.toJson())); await p.setString('c_products',jsonEncode(products.map((e)=>e.toJson()).toList())); }catch(_){} }
  Future<void> _save() async {
    final p=await SharedPreferences.getInstance(); await p.setInt('lang',lang); await _cache();
    if(isAdmin){
      _settingsTimer?.cancel();
      _settingsTimer=Timer(const Duration(milliseconds:700),() async { try{ await sb.from('app_settings').upsert({'id':1,'data':settings.toJson(),'updated_at':DateTime.now().toUtc().toIso8601String()}); }catch(e){ _err(e); } });
    }
  }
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
  double get cartTotal=>cart.entries.fold(0,(a,e){ final i=products.indexWhere((x)=>x.id==e.key); return i<0?a:a+products[i].price*e.value; });

  void toast(String m){ final s=msgKey.currentState; if(s==null) return; s.hideCurrentSnackBar(); s.showSnackBar(SnackBar(content:Text(m,textDirection:lang==0?TextDirection.rtl:TextDirection.ltr))); }

  Future<void> checkout(bool isDebt) async {
    if(cart.isEmpty) return;
    if(!loggedIn){
      toast(tr('سجّل الدخول لإتمام الطلب','Connectez-vous pour commander','Sign in to place your order'));
      await _authDialog();
      if(!loggedIn) return;
    }
    var pay='cod'; String? custId; var note='';
    if(isStaff){
      if(isDebt){
        if(customers.isEmpty){ toast(tr('أضف زبونا أولا','Ajoutez un client','Add a customer first')); return; }
        Customer? chosen=customers[0];
        final okd=await showDialog<bool>(context:ctx,builder:(c)=>StatefulBuilder(builder:(c,setS)=>AlertDialog(title:Text(tr('اختر الزبون المدين','Choisir le client','Choose the debtor customer')),content:DropdownButton<Customer>(isExpanded:true,value:chosen,items:customers.map((x)=>DropdownMenuItem(value:x,child:Text(x.name))).toList(),onChanged:(v)=>setS(()=>chosen=v)),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Annuler','Cancel'))),ElevatedButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('تأكيد','Confirmer','Confirm')))])));
        if(okd!=true||chosen==null) return;
        pay='debt'; custId=chosen!.id;
      } else { pay='cash'; }
    } else {
      var ph='',addr=''; var ok=false;
      await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('بيانات التوصيل','Livraison','Delivery details')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الهاتف','Telephone','Phone')),keyboardType:TextInputType.phone,onChanged:(v)=>ph=v),const SizedBox(height:8),TextField(decoration:InputDecoration(labelText:tr('العنوان','Adresse','Address')),onChanged:(v)=>addr=v)]),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إلغاء','Annuler','Cancel'))),ElevatedButton(onPressed:(){ if(ph.trim().isEmpty||addr.trim().isEmpty) return; ok=true; Navigator.pop(c);},child:Text(tr('تأكيد الطلب','Confirmer','Confirm order')))]));
      if(!ok) return;
      note='${tr('الهاتف','Tel','Phone')}: ${ph.trim()} | ${tr('العنوان','Adresse','Address')}: ${addr.trim()}';
    }
    try{
      final items=cart.entries.map((e)=>{'product_id':e.key,'qty':e.value}).toList();
      await sb.rpc('place_order',params:{'p_items':items,'p_payment':pay,'p_customer':custId,'p_note':note});
      cart.clear(); await _refresh();
      toast(tr('تم إتمام الطلب بنجاح','Commande terminee','Order completed successfully'));
    }catch(e){ _err(e); }
  }

  Future<void> openWhats(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${tr('المبلغ:','Montant:','Amount:')} ${c.debt} ${cur}'); final uri=Uri.parse('https://wa.me/${c.phone}?text=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> openSms(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${c.debt} ${cur}'); final uri=Uri.parse('sms:${c.phone}?body=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> backupGmail() async { final summary='${tr('مكتبة العدي - نسخة احتياطية','Librairie Aladdy - Sauvegarde','Aladdy Library - Backup')}\n${tr('المنتجات','Produits','Products')}: ${products.length}\n${tr('الزبناء','Clients','Customers')}: ${customers.length}\n${tr('الديون','Dettes','Debts')}: $totalDebt\n${tr('المداخيل','Revenus','Income')}: $income\n${tr('المصاريف','Depenses','Expenses')}: $expense\n${tr('المنتجات','Produits','Products')}: ${products.map((e)=>'${pName(e)} - ${e.price}').join(', ')}\n${tr('الزبناء','Clients','Customers')}: ${customers.map((e)=>'${e.name} - ${e.debt}').join(', ')}'; final uri=Uri.parse('https://mail.google.com/mail/?view=cm&fs=1&to=${settings.gmail}&su=${Uri.encodeComponent(tr('نسخة احتياطية - مكتبة العدي','Sauvegarde - Librairie Aladdy','Backup - Aladdy Library'))}&body=${Uri.encodeComponent(summary)}'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); else toast(tr('أدخل Gmail في المشرف العام أولا','Entrez Gmail dans Admin','Enter Gmail in Super Admin first')); }

  @override Widget build(BuildContext context){
    final pages=<int>[0,if(isStaff)...[1,2],if(isAdmin)3];
    if(!pages.contains(tab)) tab=0;
    final navItems=[
      BottomNavigationBarItem(icon:const Icon(Icons.store),label:tr('المتجر','Boutique','Store')),
      BottomNavigationBarItem(icon:const Icon(Icons.inventory),label:tr('لوحة المدير','Admin','Manager')),
      BottomNavigationBarItem(icon:const Icon(Icons.account_balance_wallet),label:tr('التسيير','Gestion','Management')),
      BottomNavigationBarItem(icon:const Icon(Icons.settings),label:tr('المشرف العام','Super Admin','Super Admin')),
    ];
    return Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr, child: MaterialApp(
      debugShowCheckedModeBanner:false, navigatorKey:navKey, scaffoldMessengerKey:msgKey,
      title: lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn),
      theme: ThemeData(primaryColor:settings.mainColor,scaffoldBackgroundColor:settings.bgColor,colorScheme:ColorScheme.fromSeed(seedColor:settings.mainColor,brightness:Brightness.light),useMaterial3:true,textTheme:TextTheme(bodyMedium:TextStyle(fontSize:settings.fontSize,color:settings.textColor),bodyLarge:TextStyle(fontSize:settings.fontSize+2,color:settings.textColor),titleMedium:TextStyle(color:settings.textColor),titleLarge:TextStyle(color:settings.textColor),labelLarge:TextStyle(color:settings.textColor)),
        cardTheme:CardTheme(color:Colors.white,elevation:2,shadowColor:Colors.black12,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18))),
        elevatedButtonTheme:ElevatedButtonThemeData(style:ElevatedButton.styleFrom(backgroundColor:settings.mainColor,foregroundColor:Colors.white,elevation:0,padding:const EdgeInsets.symmetric(horizontal:18,vertical:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),textStyle:const TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
        inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)),
        chipTheme:ChipThemeData(backgroundColor:Colors.white,selectedColor:settings.accentColor,labelStyle:TextStyle(fontWeight:FontWeight.bold,color:settings.textColor),secondaryLabelStyle:const TextStyle(fontWeight:FontWeight.bold,color:Colors.white),checkmarkColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),side:BorderSide.none))),
      home: Scaffold(
        appBar: AppBar(elevation:0,backgroundColor:settings.mainColor,foregroundColor:Colors.white,flexibleSpace:Container(decoration:BoxDecoration(gradient:LinearGradient(colors:[settings.mainColor,const Color(0xFF00B4DB)],begin:Alignment.centerRight,end:Alignment.centerLeft))),title:Row(children:[Text(settings.logoEmoji,style:const TextStyle(fontSize:26)),const SizedBox(width:8),Text(lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn))]),actions:[
          TextButton(onPressed:(){setState(()=>lang=(lang+1)%3); _save();},child:Text(lang==0?'FR':(lang==1?'EN':'عربي'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
          if(isAdmin) IconButton(icon:const Icon(Icons.admin_panel_settings),tooltip:tr('المشرف العام','Super Admin','Super Admin'),onPressed:()=>_openAdmin()),
          if(isStaff) IconButton(icon:const Icon(Icons.cloud_upload),tooltip:tr('نسخ احتياطي Gmail','Sauvegarde Gmail','Gmail backup'),onPressed:backupGmail),
          IconButton(icon:Icon(loggedIn?Icons.account_circle:Icons.login),tooltip:loggedIn?tr('حسابي','Mon compte','My account'):tr('تسجيل الدخول','Connexion','Sign in'),onPressed:loggedIn?_accountDialog:_authDialog),
        ]),
        body: tab==0?_store():(tab==1?_adminProducts():(tab==2?_manage():_adminSettings())),
        bottomNavigationBar: pages.length<2?null:BottomNavigationBar(currentIndex:pages.indexOf(tab),onTap:(i)=>setState(()=>tab=pages[i]),backgroundColor:Colors.white,elevation:8,selectedItemColor:settings.accentColor,unselectedItemColor:const Color(0xFF607D8B),selectedLabelStyle:const TextStyle(fontWeight:FontWeight.bold,fontSize:13),type:BottomNavigationBarType.fixed,items:pages.map((i)=>navItems[i]).toList()),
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
      Expanded(child:RefreshIndicator(onRefresh:_refresh,child:GridView.builder(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:0.68,crossAxisSpacing:10,mainAxisSpacing:10),itemCount:list.length,itemBuilder:(c,i){ final p=list[i]; return Card(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:InkWell(onTap:()=>_productDetails(p),child:Padding(padding:const EdgeInsets.all(10),child:Column(children:[_prodImage(p,92,44),const SizedBox(height:8),Text(pName(p),textAlign:TextAlign.center,maxLines:2,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),const Spacer(),Text('${p.price} ${cur}',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:settings.accentColor)),const SizedBox(height:6),SizedBox(width:double.infinity,child:ElevatedButton(onPressed:p.stock<=0?null:(){setState(()=>cart[p.id]=(cart[p.id]??0)+1); toast(tr('أضيف للسلة','Ajoute au panier','Added to cart'));},child:Text(p.stock<=0?tr('نفد المخزون','Epuise','Out of stock'):tr('أضف للسلة','Ajouter','Add to cart'))))])))); }))),
    ]);
  }
  void _productDetails(Product p){ showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(pName(p)),content:Column(mainAxisSize:MainAxisSize.min,children:[SizedBox(width:240,child:_prodImage(p,180,70,radius:16)),Text('${p.price} ${cur}'),Text(pDesc(p)),Text('${tr('المخزون:','Stock:','Stock:')} ${p.stock}')]),actions:[TextButton.icon(onPressed:()=>shareCampaign(p),icon:const Icon(Icons.share),label:Text(tr('مشاركة','Partager','Share'))),TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إغلاق','Fermer','Close'))),ElevatedButton(onPressed:(){setState(()=>cart[p.id]=(cart[p.id]??0)+1); Navigator.pop(c);},child:Text(tr('أضف للسلة','Ajouter','Add to cart')))])); }
  void _openCart(){ showModalBottomSheet(context:ctx,builder:(c)=>StatefulBuilder(builder:(c,setS)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(tr('السلة','Panier','Cart'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),...cart.entries.where((e)=>products.any((x)=>x.id==e.key)).map((e){ final p=products.firstWhere((x)=>x.id==e.key); return ListTile(title:Text(pName(p)),subtitle:Text('${p.price} x ${e.value}'),trailing:IconButton(icon:const Icon(Icons.delete),onPressed:(){setState(()=>cart.remove(e.key)); setS((){});}));}),Text('${tr('المجموع:','Total:','Total:')} $cartTotal ${cur}',style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),Row(children:[Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(false);},child:Text(isStaff?tr('دفع فوري','Paiement','Pay now'):tr('تأكيد الطلب - الدفع عند الاستلام','Confirmer - paiement a la livraison','Confirm order - cash on delivery')))),if(isStaff)...[const SizedBox(width:8),Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(true);},child:Text(tr('دين على زبون','Dette client','Customer debt'))))]])])))); }

  Widget _adminProducts(){ return ListView(padding:const EdgeInsets.all(12),children:[ElevatedButton.icon(onPressed:_addProduct,icon:const Icon(Icons.add),label:Text(tr('إضافة منتج جديد','Ajouter un produit','Add new product'))),...products.map((p)=>Card(child:ListTile(leading:SizedBox(width:52,height:52,child:_prodImage(p,52,26,radius:10)),title:Text(pName(p)),subtitle:Text('${catTr(p.cat)} • ${p.price} ${cur} • ${tr('مخزون:','Stock:','Stock:')} ${p.stock}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(icon:const Icon(Icons.photo_camera_outlined),onPressed:()=>_pickAndUpload(p)),IconButton(icon:const Icon(Icons.edit),onPressed:()=>_editProduct(p)),IconButton(icon:const Icon(Icons.delete,color:Colors.red),onPressed:()=>_deleteProduct(p))]))))]); }
  Future<void> _addProduct() async { var nAr='',nFr='',nEn='',cat=settings.categories.isEmpty?'عام':settings.categories.first,pr=''; await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('منتج جديد','Nouveau produit','New product')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الاسم بالعربية','Nom AR','Name in Arabic')),onChanged:(v)=>nAr=v),TextField(decoration:InputDecoration(labelText:tr('الاسم بالفرنسية','Nom FR','Name in French')),onChanged:(v)=>nFr=v),TextField(decoration:InputDecoration(labelText:tr('الاسم بالإنجليزية','Nom EN','Name in English')),onChanged:(v)=>nEn=v),DropdownButtonFormField<String>(value:cat,decoration:InputDecoration(labelText:tr('الصنف / المجال','Categorie','Category')),items:settings.categories.map((x)=>DropdownMenuItem(value:x,child:Text(catTr(x)))).toList(),onChanged:(v)=>cat=v??cat),TextField(decoration:InputDecoration(labelText:tr('السعر','Prix','Price')),keyboardType:TextInputType.number,onChanged:(v)=>pr=v)]),actions:[TextButton(onPressed:(){ if(nAr.isNotEmpty){ _insertProduct(nAr,nFr,nEn,cat,double.tryParse(pr)??0); } Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save')))])); }
  Future<void> _editProduct(Product p) async {
    final prC=TextEditingController(text:p.price.toString()), stC=TextEditingController(text:p.stock.toString());
    await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('تعديل المنتج','Modifier','Edit product')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:prC,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('السعر','Prix','Price'))),const SizedBox(height:8),TextField(controller:stC,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('المخزون','Stock','Stock')))]),actions:[TextButton(onPressed:(){ _updateProduct(p,double.tryParse(prC.text)??p.price,int.tryParse(stC.text)??p.stock); Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save')))]));
  }

  Widget _manage(){ return ListView(padding:const EdgeInsets.all(14),children:[
    Wrap(spacing:8,runSpacing:8,children:[_stat(tr('المداخيل','Revenus','Income'),income),_stat(tr('المصاريف','Depenses','Expenses'),expense),_stat(tr('الربح','Benefice','Profit'),income-expense),_stat(tr('الديون','Dettes','Debts'),totalDebt)]),
    const SizedBox(height:12),
    ElevatedButton.icon(onPressed:_addTx,icon:const Icon(Icons.add),label:Text(tr('إضافة مدخول / مصروف','Ajouter revenu / depense','Add income / expense'))),
    ElevatedButton.icon(onPressed:_addCustomer,icon:const Icon(Icons.person_add),label:Text(tr('إضافة زبون','Ajouter client','Add customer'))),
    const SizedBox(height:12), Text(tr('الزبناء والديون','Clients et dettes','Customers and debts'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    ...customers.map((c)=>Card(child:ListTile(title:Text(c.name),subtitle:Text('${c.phone} • ${tr('الدين:','Dette:','Debt:')} ${c.debt} ${cur}'),trailing:c.debt>0?Row(mainAxisSize:MainAxisSize.min,children:[IconButton(icon:const Icon(Icons.chat,color:Colors.green),tooltip:'WhatsApp',onPressed:()=>openWhats(c)),IconButton(icon:const Icon(Icons.sms,color:Colors.blue),tooltip:'SMS',onPressed:()=>openSms(c)),IconButton(icon:const Icon(Icons.payments),tooltip:tr('سداد','Paiement','Pay'),onPressed:()=>_payDebt(c))]):null))),
    const SizedBox(height:12), Text(tr('الطلبات','Commandes','Orders'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    ...orders.map(_orderTile),
    const SizedBox(height:12), Text(tr('المداخيل والمصاريف','Revenus et depenses','Income and expenses'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    ...txs.map((t)=>ListTile(title:Text(txDesc(t)),subtitle:Text('${catTr(t.cat)} • ${t.date}'),trailing:Text('${t.type=='income'?'+':'-'}${t.amount} ${cur}',style:TextStyle(color:t.type=='income'?Colors.green:Colors.red,fontWeight:FontWeight.bold)))),
  ]); }
  Widget _stat(String l,double v){ final cols=[const Color(0xFF00A676),const Color(0xFFFF5252),const Color(0xFF0091EA),const Color(0xFFFF8A00)]; final c=cols[l.length%4]; return Container(width:160,padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:c,borderRadius:BorderRadius.circular(18)),child:Column(children:[Text(l,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.bold)),const SizedBox(height:6),Text('${v.toStringAsFixed(0)} ${cur}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:20))])); }
  Future<void> _addTx() async {
    var desc='',amt='';
    await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('عملية جديدة','Nouvelle operation','New transaction')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الوصف','Description','Description')),onChanged:(v)=>desc=v),TextField(decoration:InputDecoration(labelText:tr('المبلغ','Montant','Amount')),keyboardType:TextInputType.number,onChanged:(v)=>amt=v)]),actions:[TextButton(onPressed:(){ _insertTx('income',desc,amt); Navigator.pop(c);},child:Text(tr('حفظ كمدخول','Enregistrer revenu','Save as income'))),TextButton(onPressed:(){ _insertTx('expense',desc,amt); Navigator.pop(c);},child:Text(tr('حفظ كمصروف','Enregistrer depense','Save as expense')))]));
  }
  Future<void> _addCustomer() async { var n='',ph=''; await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('زبون جديد','Nouveau client','New customer')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الاسم','Nom','Name')),onChanged:(v)=>n=v),TextField(decoration:InputDecoration(labelText:tr('الهاتف','Telephone','Phone')),onChanged:(v)=>ph=v)]),actions:[TextButton(onPressed:(){ if(n.isNotEmpty){ _insertCustomer(n,ph); } Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save')))])); }
  Future<void> _payDebt(Customer c) async { var amt=''; await showDialog(context:ctx,builder:(ctx)=>AlertDialog(title:Text('${tr('سداد دين','Paiement dette','Pay debt')} - ${c.name}'),content:TextField(decoration:InputDecoration(labelText:tr('مبلغ السداد','Montant','Payment amount')),keyboardType:TextInputType.number,onChanged:(v)=>amt=v),actions:[TextButton(onPressed:(){ _payDebtDb(c,double.tryParse(amt)??0); Navigator.pop(ctx);},child:Text(tr('تأكيد','Confirmer','Confirm')))])); }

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
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.green.withOpacity(0.1),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('☁️ ${tr('متصل بقاعدة البيانات','Connecte a la base de donnees','Connected to the database')}',style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('البيانات محفوظة في السحابة ومتزامنة بين كل الأجهزة. عند انقطاع الإنترنت يعرض التطبيق آخر نسخة محفوظة.','Les donnees sont synchronisees dans le cloud.','Data is stored in the cloud and synced across devices. When offline the app shows the last saved copy.'))])),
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
  void renameCat(int i,String v){ v=v.trim(); if(v.isEmpty||settings.categories[i]==v) return; final old=settings.categories[i]; settings.categories[i]=v; for(final p in products) if(p.cat==old) p.cat=v; if(settings.catIcons.containsKey(old)) settings.catIcons[v]=settings.catIcons.remove(old)!; if(filterCat==old) filterCat=v; if(isStaff) _enqueue(() async { await sb.from('products').update({'cat':v}).eq('cat',old); }); _save(); }
  void addCat(){ setState(()=>settings.categories.add('${tr('مجال جديد','Nouvelle categorie','New category')} ${settings.categories.length+1}')); _save(); }
  void deleteCat(int i){ if(settings.categories.length<=1) return; setState(()=>settings.categories.removeAt(i)); _save(); }
  Future<void> openLink(String u) async { u=u.trim(); if(u.isEmpty){ toast(tr('أضف الرابط أولا في المشرف العام','Ajoutez le lien','Add the link first in Super Admin')); return; } if(!u.startsWith('http')) u='https://'+u; final uri=Uri.parse(u); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> shareCampaign(Product? p) async {
    final store=lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn);
    final links=[settings.facebook,settings.tiktok,settings.instagram,settings.youtube,settings.website].where((e)=>e.trim().isNotEmpty).join(' \n');
    final text=p==null ? '${settings.logoEmoji} $store\n${tr('زوروا متجرنا','Visitez notre boutique','Visit our store')}\n${settings.address} • ${settings.hours}\nWhatsApp: ${settings.whatsapp}\n$links' : '${settings.logoEmoji} $store\n${p.icon} ${pName(p)}\n${p.price} $cur\n${pDesc(p)}\n${settings.address}\nWhatsApp: ${settings.whatsapp}\n$links';
    if(!mounted) return;
    showModalBottomSheet(context:ctx,builder:(c)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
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

  // ===================== قاعدة البيانات والحسابات =====================
  String _errMsg(Object e){
    var m=(e is PostgrestException)?e.message:((e is AuthException)?e.message:e.toString());
    if(m.contains('row-level security')||m.contains('not allowed')) m=tr('ليست لديك صلاحية لهذه العملية','Action non autorisee','You do not have permission');
    else if(m.contains('SocketException')||m.contains('Failed host lookup')||m.contains('ClientException')) m=tr('لا يوجد اتصال بالإنترنت','Pas de connexion internet','No internet connection');
    else if(m.contains('Invalid login credentials')) m=tr('البريد أو كلمة السر غير صحيحة','Email ou mot de passe incorrect','Wrong email or password');
    else if(m.contains('already registered')) m=tr('هذا البريد مسجل مسبقا','Email deja utilise','Email already registered');
    else if(m.startsWith('insufficient stock')) m='${tr('المخزون غير كاف:','Stock insuffisant:','Insufficient stock:')}${m.contains(':')?m.split(':').last:''}';
    return m;
  }
  void _err(Object e)=>toast(_errMsg(e));

  Future<void> _authDialog() async {
    final nav=navKey.currentState; if(nav==null) return;
    await nav.push<bool>(MaterialPageRoute(builder:(c)=>AuthPage(tr:tr,errText:_errMsg,lang:lang,mainColor:settings.mainColor,accentColor:settings.accentColor,logo:settings.logoEmoji,storeName:lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn))));
    await _refresh();
    if(loggedIn) toast('${tr('مرحبا','Bienvenue','Welcome')} ${userName.isEmpty?'':userName}');
  }

  void _accountDialog(){
    final u=sb.auth.currentUser;
    final rl={'admin':tr('مشرف عام','Super Admin','Super Admin'),'manager':tr('مدير','Gerant','Manager'),'customer':tr('عميل','Client','Customer')}[role]??role;
    showDialog(context:ctx,builder:(c)=>AlertDialog(
      title:Text(userName.isEmpty?(u?.email??''):userName),
      content:Text('${u?.email??''}\n$rl'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إغلاق','Fermer','Close'))),
        TextButton(onPressed:(){ Navigator.pop(c); _myOrders(); },child:Text(tr('طلباتي','Mes commandes','My orders'))),
        ElevatedButton(onPressed:() async { Navigator.pop(c); await sb.auth.signOut(); tab=0; await _refresh(); },child:Text(tr('تسجيل الخروج','Deconnexion','Sign out'))),
      ],
    ));
  }

  Future<void> _insertProduct(String nAr,String nFr,String nEn,String cat,double price) async {
    try{
      final r=await sb.from('products').insert({'name_ar':nAr,'name_fr':nFr.isEmpty?nAr:nFr,'name_en':nEn,'cat':cat,'price':price}).select().single();
      setState(()=>products.add(Product.fromDb(Map<String,dynamic>.from(r)))); await _cache();
    }catch(e){ _err(e); }
  }
  Future<void> _updateProduct(Product p,double price,int stock) async {
    try{ await sb.from('products').update({'price':price,'stock':stock}).eq('id',p.id); setState((){ p.price=price; p.stock=stock; }); await _cache(); }catch(e){ _err(e); }
  }
  Future<void> _deleteProduct(Product p) async {
    final ok=await showDialog<bool>(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('حذف المنتج؟','Supprimer ?','Delete product?')),content:Text(pName(p)),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Annuler','Cancel'))),ElevatedButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('حذف','Supprimer','Delete')))]));
    if(ok!=true) return;
    try{ await sb.from('products').delete().eq('id',p.id); setState((){ products.remove(p); cart.remove(p.id); }); await _cache(); }catch(e){ _err(e); }
  }
  Future<void> _insertCustomer(String n,String ph) async {
    try{ final r=await sb.from('customers').insert({'name':n,'phone':ph}).select().single(); setState(()=>customers.add(Customer.fromDb(Map<String,dynamic>.from(r)))); }catch(e){ _err(e); }
  }
  Future<void> _insertTx(String type,String desc,String amt) async {
    final a=double.tryParse(amt)??0;
    if(a<=0){ toast(tr('أدخل مبلغا صحيحا','Entrez un montant valide','Enter a valid amount')); return; }
    try{ final r=await sb.from('transactions').insert({'type':type,'cat':'عام','description':desc,'amount':a,'created_by':sb.auth.currentUser?.id}).select().single(); setState(()=>txs.insert(0,Tx.fromDb(Map<String,dynamic>.from(r)))); }catch(e){ _err(e); }
  }
  Future<void> _payDebtDb(Customer c,double v) async {
    if(v<=0||c.debt<=0) return;
    final nd=(c.debt-v)<0?0.0:(c.debt-v); final paid=c.debt-nd;
    try{
      await sb.from('customers').update({'debt':nd}).eq('id',c.id);
      final r=await sb.from('transactions').insert({'type':'income','cat':'مبيعات','description':'سداد دين - ${c.name}','amount':paid,'created_by':sb.auth.currentUser?.id}).select().single();
      setState((){ c.debt=nd; txs.insert(0,Tx.fromDb(Map<String,dynamic>.from(r))); });
    }catch(e){ _err(e); }
  }

  // ===================== صور المنتجات =====================
  Widget _prodImage(Product p,double h,double fs,{double radius=14}){
    final fallback=Center(child:Text(p.icon,style:TextStyle(fontSize:fs)));
    final has=p.imageUrl!=null&&p.imageUrl!.isNotEmpty;
    final out=p.stock<=0;
    return ClipRRect(borderRadius:BorderRadius.circular(radius),child:Container(width:double.infinity,height:h,color:catColor(p.cat).withOpacity(0.15),child:Stack(fit:StackFit.expand,children:[
      has?Image.network(p.imageUrl!,fit:BoxFit.cover,errorBuilder:(c,e,s)=>fallback,loadingBuilder:(c,w,pr)=>pr==null?w:const Center(child:SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2)))):fallback,
      if(out&&h>=90) Container(color:const Color(0x99000000),alignment:Alignment.center,child:Text(tr('نفد المخزون','Epuise','Out of stock'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
    ])));
  }

  Future<void> _pickAndUpload(Product p) async {
    final src=await showModalBottomSheet<ImageSource>(context:ctx,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.photo_camera),title:Text(tr('التقاط صورة','Prendre une photo','Take a photo')),onTap:()=>Navigator.pop(c,ImageSource.camera)),
      ListTile(leading:const Icon(Icons.photo_library),title:Text(tr('اختيار من المعرض','Depuis la galerie','Choose from gallery')),onTap:()=>Navigator.pop(c,ImageSource.gallery)),
    ])));
    if(src==null) return;
    try{
      final x=await ImagePicker().pickImage(source:src,maxWidth:1000,maxHeight:1000,imageQuality:80);
      if(x==null) return;
      toast(tr('جاري رفع الصورة...','Telechargement...','Uploading image...'));
      final bytes=await x.readAsBytes();
      final path='${p.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await sb.storage.from('product-images').uploadBinary(path,bytes,fileOptions:const FileOptions(contentType:'image/jpeg'));
      final url=sb.storage.from('product-images').getPublicUrl(path);
      await sb.from('products').update({'image_url':url}).eq('id',p.id);
      setState(()=>p.imageUrl=url); await _cache();
      toast(tr('تم حفظ الصورة','Image enregistree','Image saved'));
    }catch(e){ _err(e); }
  }

  // ===================== طلباتي (للعميل) =====================
  Color _statusColor(String s)=>{'new':const Color(0xFF1E88E5),'preparing':const Color(0xFFFB8C00),'shipped':const Color(0xFF5E35B1),'delivered':const Color(0xFF2E7D32),'returned':const Color(0xFFE53935),'cancelled':const Color(0xFF757575)}[s]??const Color(0xFF607D8B);
  IconData _statusIcon(String s)=>{'new':Icons.fiber_new,'preparing':Icons.inventory_2_outlined,'shipped':Icons.local_shipping_outlined,'delivered':Icons.check_circle_outline,'returned':Icons.undo,'cancelled':Icons.cancel_outlined}[s]??Icons.receipt_long;

  Future<void> _myOrders() async {
    final u=sb.auth.currentUser; if(u==null) return;
    List<Map<String,dynamic>> rows=[];
    try{
      final r=await sb.from('orders').select('*, order_items(name,qty,price)').eq('user_id',u.id).order('created_at',ascending:false).limit(50);
      rows=(r as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
    }catch(e){ _err(e); return; }
    if(!mounted) return;
    await showModalBottomSheet(context:ctx,isScrollControlled:true,builder:(c)=>SizedBox(height:MediaQuery.of(c).size.height*0.75,child:Column(children:[
      Padding(padding:const EdgeInsets.all(16),child:Text(tr('طلباتي','Mes commandes','My orders'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
      Expanded(child:rows.isEmpty?Center(child:Text(tr('لا توجد طلبات بعد','Aucune commande','No orders yet'))):ListView(padding:const EdgeInsets.symmetric(horizontal:12),children:rows.map(_myOrderCard).toList())),
    ])));
  }
  Widget _myOrderCard(Map<String,dynamic> o){
    final items=((o['order_items'] as List?)??[]).map((i)=>'${i['name']} x${i['qty']}').join(' ، ');
    final st=(o['status'] as String?)??'new';
    final date=(o['created_at'] as String?)?.substring(0,10)??'';
    return Card(child:ListTile(isThreeLine:true,leading:Icon(_statusIcon(st),color:_statusColor(st),size:30),title:Text('${(o['total'] as num).toStringAsFixed(0)} $cur',style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text('$date\n$items'),trailing:Chip(label:Text(_statusTr(st),style:TextStyle(color:_statusColor(st),fontWeight:FontWeight.bold)),backgroundColor:_statusColor(st).withOpacity(0.12))));
  }

  // ===================== تنبيه الطلبات الجديدة (للمدير) =====================
  Timer? _poll; int _newCount=-1;
  Future<void> _pollOrders() async {
    if(!isStaff){ _newCount=-1; return; }
    try{
      final r=await sb.from('orders').select('id').eq('status','new');
      final n=(r as List).length;
      if(_newCount>=0&&n>_newCount){ toast('🔔 ${tr('وصل طلب جديد!','Nouvelle commande !','New order received!')}'); await _refresh(); }
      _newCount=n;
    }catch(_){}
  }

  // ===================== الطلبات (للمدير) =====================
  final _statuses=['new','preparing','shipped','delivered','returned','cancelled'];
  String _statusTr(String s)=>{'new':tr('جديد','Nouveau','New'),'preparing':tr('قيد التجهيز','En preparation','Preparing'),'shipped':tr('شُحن','Expedie','Shipped'),'delivered':tr('تم التسليم','Livre','Delivered'),'returned':tr('مرتجع','Retourne','Returned'),'cancelled':tr('ملغى','Annule','Cancelled')}[s]??s;
  Widget _orderTile(Map<String,dynamic> o){
    final items=((o['order_items'] as List?)??[]).map((i)=>'${i['name']} x${i['qty']}').join(' ، ');
    final st=(o['status'] as String?)??'new';
    final pay={'cod':tr('عند الاستلام','A la livraison','Cash on delivery'),'cash':tr('نقدا','Especes','Cash'),'debt':tr('دين','Dette','Debt')}[o['payment_method']]??'';
    final date=(o['created_at'] as String?)?.substring(0,10)??'';
    return Card(child:ListTile(isThreeLine:true,title:Text('${(o['total'] as num).toStringAsFixed(0)} $cur • ${_statusTr(st)}'),subtitle:Text('$date • $pay\n$items\n${o['note']??''}'),trailing:PopupMenuButton<String>(icon:const Icon(Icons.edit_note),onSelected:(s)=>_setOrderStatus(o,s),itemBuilder:(c)=>_statuses.map((s)=>PopupMenuItem(value:s,child:Text(_statusTr(s)))).toList())));
  }
  Future<void> _setOrderStatus(Map<String,dynamic> o,String s) async {
    try{ await sb.from('orders').update({'status':s}).eq('id',o['id']); setState(()=>o['status']=s); }catch(e){ _err(e); }
  }
}

// ============================================================
// صفحة تسجيل الدخول / إنشاء حساب (صفحة كاملة مستقلة)
// ============================================================
class AuthPage extends StatefulWidget {
  final String Function(String,String,[String?]) tr;
  final String Function(Object) errText;
  final int lang;
  final Color mainColor, accentColor;
  final String logo, storeName;
  const AuthPage({super.key,required this.tr,required this.errText,required this.lang,required this.mainColor,required this.accentColor,required this.logo,required this.storeName});
  @override State<AuthPage> createState()=>_AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey=GlobalKey<FormState>();
  final _name=TextEditingController(), _phone=TextEditingController(), _email=TextEditingController(), _pass=TextEditingController(), _pass2=TextEditingController();
  bool signup=false, hide=true, busy=false;
  String? error, info;
  String t(String ar,String fr,[String? en])=>widget.tr(ar,fr,en);

  @override void dispose(){ _name.dispose(); _phone.dispose(); _email.dispose(); _pass.dispose(); _pass2.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if(!(_formKey.currentState?.validate()??false)) return;
    setState((){ busy=true; error=null; info=null; });
    try{
      if(signup){
        await sb.auth.signUp(email:_email.text.trim(),password:_pass.text,data:{'full_name':_name.text.trim(),'phone':_phone.text.trim()});
      } else {
        await sb.auth.signInWithPassword(email:_email.text.trim(),password:_pass.text);
      }
      if(sb.auth.currentUser!=null){ if(mounted) Navigator.pop(context,true); return; }
      if(mounted) setState(()=>info=t('تم إنشاء الحساب. تحقق من بريدك الإلكتروني لتأكيده ثم سجّل الدخول.','Compte cree. Verifiez votre email puis connectez-vous.','Account created. Check your email to confirm, then sign in.'));
    }catch(e){
      if(mounted) setState(()=>error=widget.errText(e));
    }
    if(mounted) setState(()=>busy=false);
  }

  InputDecoration _deco(String label,IconData icon,{Widget? suffix}){
    OutlineInputBorder b(Color c,double w)=>OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:w==0?BorderSide.none:BorderSide(color:c,width:w));
    return InputDecoration(labelText:label,prefixIcon:Icon(icon,color:widget.mainColor),suffixIcon:suffix,filled:true,fillColor:const Color(0xFFF4F7F6),contentPadding:const EdgeInsets.symmetric(vertical:16,horizontal:12),border:b(Colors.transparent,0),enabledBorder:b(Colors.transparent,0),focusedBorder:b(widget.mainColor,1.6),errorBorder:b(const Color(0xFFE53935),1),focusedErrorBorder:b(const Color(0xFFE53935),1.6));
  }

  Widget _seg(String label,bool selected,VoidCallback onTap)=>Expanded(child:GestureDetector(onTap:onTap,child:AnimatedContainer(duration:const Duration(milliseconds:200),padding:const EdgeInsets.symmetric(vertical:12),decoration:BoxDecoration(color:selected?widget.mainColor:Colors.transparent,borderRadius:BorderRadius.circular(12)),child:Center(child:Text(label,style:TextStyle(fontWeight:FontWeight.bold,fontSize:15,color:selected?Colors.white:const Color(0xFF607D8B)))))));

  Widget _banner(String msg,bool isErr)=>Container(width:double.infinity,margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:isErr?const Color(0xFFFFEBEE):const Color(0xFFE8F5E9),borderRadius:BorderRadius.circular(12)),child:Row(children:[Icon(isErr?Icons.error_outline:Icons.check_circle_outline,color:isErr?const Color(0xFFE53935):const Color(0xFF2E7D32),size:22),const SizedBox(width:8),Expanded(child:Text(msg,style:TextStyle(color:isErr?const Color(0xFFB71C1C):const Color(0xFF1B5E20),fontSize:14)))]));

  void _switch(bool toSignup)=>setState((){ signup=toSignup; error=null; info=null; });

  @override Widget build(BuildContext context){
    final main=widget.mainColor;
    return Directionality(
      textDirection:widget.lang==0?TextDirection.rtl:TextDirection.ltr,
      child:Scaffold(
        backgroundColor:const Color(0xFFF4F7F6),
        body:Stack(children:[
          Container(height:320,decoration:BoxDecoration(gradient:LinearGradient(colors:[main,const Color(0xFF00B4DB)],begin:Alignment.topRight,end:Alignment.bottomLeft),borderRadius:const BorderRadius.only(bottomLeft:Radius.circular(44),bottomRight:Radius.circular(44)))),
          SafeArea(child:SingleChildScrollView(
            padding:const EdgeInsets.fromLTRB(20,0,20,24),
            child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:Column(children:[
              Align(alignment:AlignmentDirectional.centerStart,child:const BackButton(color:Colors.white)),
              Container(width:88,height:88,decoration:const BoxDecoration(color:Colors.white,shape:BoxShape.circle,boxShadow:[BoxShadow(color:Color(0x33000000),blurRadius:16,offset:Offset(0,6))]),child:Center(child:Text(widget.logo,style:const TextStyle(fontSize:46)))),
              const SizedBox(height:12),
              Text(widget.storeName,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:26,fontWeight:FontWeight.bold)),
              const SizedBox(height:4),
              Text(signup?t('أنشئ حسابك وابدأ التسوق','Creez votre compte et commencez','Create your account and start shopping'):t('مرحبا بعودتك','Bon retour parmi nous','Welcome back'),style:const TextStyle(color:Color(0xE6FFFFFF),fontSize:15)),
              const SizedBox(height:22),
              Container(
                padding:const EdgeInsets.all(20),
                decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(26),boxShadow:const [BoxShadow(color:Color(0x1A000000),blurRadius:24,offset:Offset(0,10))]),
                child:Form(key:_formKey,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  Container(padding:const EdgeInsets.all(4),decoration:BoxDecoration(color:const Color(0xFFF4F7F6),borderRadius:BorderRadius.circular(14)),child:Row(children:[
                    _seg(t('تسجيل الدخول','Connexion','Sign in'),!signup,()=>_switch(false)),
                    _seg(t('حساب جديد','Nouveau compte','Sign up'),signup,()=>_switch(true)),
                  ])),
                  const SizedBox(height:18),
                  if(error!=null) _banner(error!,true),
                  if(info!=null) _banner(info!,false),
                  if(signup) ...[
                    TextFormField(controller:_name,textInputAction:TextInputAction.next,decoration:_deco(t('الاسم الكامل','Nom complet','Full name'),Icons.person_outline),validator:(v)=>(v==null||v.trim().isEmpty)?t('أدخل اسمك','Entrez votre nom','Enter your name'):null),
                    const SizedBox(height:12),
                    TextFormField(controller:_phone,keyboardType:TextInputType.phone,textDirection:TextDirection.ltr,textInputAction:TextInputAction.next,decoration:_deco(t('رقم الهاتف (اختياري)','Telephone (optionnel)','Phone (optional)'),Icons.phone_outlined)),
                    const SizedBox(height:12),
                  ],
                  TextFormField(controller:_email,keyboardType:TextInputType.emailAddress,textDirection:TextDirection.ltr,textInputAction:TextInputAction.next,decoration:_deco(t('البريد الإلكتروني','Email','Email'),Icons.mail_outline),validator:(v){ final s=(v??'').trim(); return (s.contains('@')&&s.contains('.'))?null:t('أدخل بريدا صحيحا','Email invalide','Enter a valid email'); }),
                  const SizedBox(height:12),
                  TextFormField(controller:_pass,obscureText:hide,textDirection:TextDirection.ltr,textInputAction:signup?TextInputAction.next:TextInputAction.done,onFieldSubmitted:(_){ if(!signup&&!busy) _submit(); },decoration:_deco(t('كلمة السر','Mot de passe','Password'),Icons.lock_outline,suffix:IconButton(icon:Icon(hide?Icons.visibility_off_outlined:Icons.visibility_outlined),onPressed:()=>setState(()=>hide=!hide))),validator:(v)=>(v==null||v.length<6)?t('6 أحرف على الأقل','6 caracteres minimum','At least 6 characters'):null),
                  if(signup) ...[
                    const SizedBox(height:12),
                    TextFormField(controller:_pass2,obscureText:hide,textDirection:TextDirection.ltr,textInputAction:TextInputAction.done,onFieldSubmitted:(_){ if(!busy) _submit(); },decoration:_deco(t('تأكيد كلمة السر','Confirmer le mot de passe','Confirm password'),Icons.lock_reset_outlined),validator:(v)=>v!=_pass.text?t('كلمتا السر غير متطابقتين','Les mots de passe different','Passwords do not match'):null),
                  ],
                  const SizedBox(height:20),
                  SizedBox(height:52,child:ElevatedButton(
                    onPressed:busy?null:_submit,
                    style:ElevatedButton.styleFrom(backgroundColor:main,foregroundColor:Colors.white,disabledBackgroundColor:main.withOpacity(0.6),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),
                    child:busy?const SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2.5,color:Colors.white)):Text(signup?t('إنشاء الحساب','Creer le compte','Create account'):t('دخول','Se connecter','Sign in'),style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
                  )),
                ])),
              ),
              const SizedBox(height:12),
              TextButton.icon(onPressed:busy?null:()=>Navigator.pop(context,false),icon:const Icon(Icons.storefront_outlined),label:Text(t('تصفّح المتجر كزائر','Parcourir comme invite','Browse as guest'),style:const TextStyle(fontSize:15,fontWeight:FontWeight.bold))),
              const SizedBox(height:4),
              Text(t('🔒 بياناتك مشفّرة ومحمية','🔒 Vos donnees sont protegees','🔒 Your data is encrypted and protected'),style:const TextStyle(color:Color(0xFF90A4AE),fontSize:12.5)),
            ]))),
          )),
        ]),
      ),
    );
  }
}
