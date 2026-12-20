import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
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
  Color bgColor = const Color(0xFFF4F7F6);
  Color textColor = const Color(0xFF222222);
  String logoEmoji = '📚';
  String logoUrl = '';
  String gmail = '';
  String whatsapp = '212600000000';
  String phone = '';
  String address = 'تفتشنا، إقليم زاكورة، المغرب';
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
  Map<String,dynamic> toJson()=>{'storeAr':storeAr,'storeFr':storeFr,'logoEmoji':logoEmoji,'logoUrl':logoUrl,'gmail':gmail,'whatsapp':whatsapp,'phone':phone,'address':address,'hours':hours,'currency':currency,'reminderAr':reminderAr,'reminderFr':reminderFr,'catIcons':catIcons,'storeEn':storeEn,'reminderEn':reminderEn,'fontSize':fontSize,'mainColor':mainColor.value,'accentColor':accentColor.value,'bgColor':bgColor.value,'textColor':textColor.value,'categories':categories,'facebook':facebook,'tiktok':tiktok,'instagram':instagram,'youtube':youtube,'telegram':telegram,'website':website};
  static Settings fromJson(Map<String,dynamic> j){ var s=Settings(); s.storeAr=j['storeAr']??s.storeAr; s.storeFr=j['storeFr']??s.storeFr; s.logoEmoji=j['logoEmoji']??s.logoEmoji; s.logoUrl=j['logoUrl']??''; s.gmail=j['gmail']??''; s.whatsapp=j['whatsapp']??s.whatsapp; s.phone=j['phone']??''; s.address=j['address']??s.address; s.hours=j['hours']??s.hours; s.currency=j['currency']??'د.م.'; s.reminderAr=j['reminderAr']??s.reminderAr; s.reminderFr=j['reminderFr']??s.reminderFr; s.storeEn=j['storeEn']??s.storeEn; s.reminderEn=j['reminderEn']??s.reminderEn; s.fontSize=(j['fontSize'] as num?)?.toDouble()??16; if(j['mainColor']!=null)s.mainColor=Color(j['mainColor']); if(j['accentColor']!=null)s.accentColor=Color(j['accentColor']); if(j['bgColor']!=null)s.bgColor=Color(j['bgColor']); if(j['textColor']!=null)s.textColor=Color(j['textColor']); if(j['categories']!=null)s.categories=List<String>.from(j['categories']); s.facebook=j['facebook']??''; s.tiktok=j['tiktok']??''; s.instagram=j['instagram']??''; s.youtube=j['youtube']??''; s.telegram=j['telegram']??''; s.website=j['website']??''; if(j['catIcons']!=null) s.catIcons=Map<String,String>.from(j['catIcons']); return s; }
}

class Product {
  String id, nameAr, nameFr, nameEn, cat, descAr, descFr, descEn, icon;
  String? imageUrl; double? oldPrice;
  int get discountPct=>(oldPrice!=null&&oldPrice!>price)?(((oldPrice!-price)/oldPrice!)*100).round():0;
  double price; int stock; bool available;
  Product({required this.id, required this.nameAr, required this.nameFr, required this.cat, required this.price, this.stock=20, this.available=true, this.nameEn='', this.descAr='', this.descFr='', this.descEn='', this.icon='📦', this.imageUrl, this.oldPrice});
  Map<String,dynamic> toJson()=>{'id':id,'nameAr':nameAr,'nameFr':nameFr,'cat':cat,'price':price,'stock':stock,'available':available,'descAr':descAr,'descFr':descFr,'nameEn':nameEn,'descEn':descEn,'icon':icon,'imageUrl':imageUrl,'oldPrice':oldPrice};
  static Product fromJson(Map<String,dynamic> j)=>Product(id:j['id'],nameAr:j['nameAr'],nameFr:j['nameFr'],cat:j['cat'],price:(j['price'] as num).toDouble(),stock:j['stock']??20,available:j['available']??true,descAr:j['descAr']??'',descFr:j['descFr']??'',nameEn:j['nameEn']??'',descEn:j['descEn']??'',icon:j['icon']??'📦',imageUrl:j['imageUrl'],oldPrice:(j['oldPrice'] as num?)?.toDouble());
  static Product fromDb(Map<String,dynamic> j)=>Product(id:j['id'].toString(),nameAr:j['name_ar']??'',nameFr:j['name_fr']??'',nameEn:j['name_en']??'',cat:j['cat']??'',price:(j['price'] as num).toDouble(),stock:(j['stock'] as num?)?.toInt()??0,available:j['available']??true,descAr:j['desc_ar']??'',descFr:j['desc_fr']??'',descEn:j['desc_en']??'',icon:j['icon']??'📦',imageUrl:j['image_url'],oldPrice:(j['old_price'] as num?)?.toDouble());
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
  String role='guest', userName='', userAvatar=''; Timer? _settingsTimer; Future<void> _dbChain=Future.value();
  final navKey=GlobalKey<NavigatorState>(); final msgKey=GlobalKey<ScaffoldMessengerState>();
  BuildContext get ctx=>navKey.currentContext!;
  bool get loggedIn=>sb.auth.currentUser!=null;
  bool get isStaff=>role=='accountant'||role=='manager'||role=='admin';
  bool get isManager=>role=='manager'||role=='admin';
  bool get isAdmin=>role=='admin';
  void _enqueue(Future<void> Function() f){ _dbChain=_dbChain.then((_)=>f()).catchError((_){}); }

  @override void initState(){ super.initState(); _load(); _poll=Timer.periodic(const Duration(seconds:45),(_)=>_pollOrders()); _bannerTimer=Timer.periodic(const Duration(seconds:4),(_){ if(tab==0&&_bannerCtl.hasClients){ _bannerCtl.animateToPage((_bannerIdx+1)%3,duration:const Duration(milliseconds:450),curve:Curves.easeInOut); } }); }
  @override void dispose(){ _poll?.cancel(); _bannerTimer?.cancel(); _bannerCtl.dispose(); _settingsTimer?.cancel(); super.dispose(); }
  Future<void> _load() async {
    final p=await SharedPreferences.getInstance(); lang=p.getInt('lang')??0; fav=(p.getStringList('fav')??[]).toSet();
    if(loggedIn){ role=p.getString('c_role')??'customer'; userAvatar=p.getString('c_avatar')??''; }
    try{ if(p.getString('c_settings')!=null) settings=Settings.fromJson(jsonDecode(p.getString('c_settings')!)); if(p.getString('c_products')!=null) products=(jsonDecode(p.getString('c_products')!) as List).map((e)=>Product.fromJson(e)).toList(); }catch(_){}
    setState((){});
    await _refresh();
  }
  Future<void> _loadRole() async {
    final u=sb.auth.currentUser;
    if(u==null){ role='guest'; userName=''; userAvatar=''; }
    else {
      Map<String,dynamic>? r;
      try{ r=await sb.from('profiles').select('role,full_name,active,avatar_url').eq('id',u.id).maybeSingle(); }
      catch(_){ r=await sb.from('profiles').select('role,full_name').eq('id',u.id).maybeSingle(); }
      if(r!=null && r['active']==false){
        await sb.auth.signOut(); role='guest'; userName=''; userAvatar='';
        toast(tr('حسابك موقوف. تواصل مع الإدارة','Compte suspendu. Contactez l administration','Your account is suspended. Contact the administrators'));
      } else { role=(r?['role'] as String?)??'customer'; userName=(r?['full_name'] as String?)??''; userAvatar=(r?['avatar_url'] as String?)??''; }
    }
    final p=await SharedPreferences.getInstance(); await p.setString('c_role',role); await p.setString('c_avatar',userAvatar);
  }
  Future<void> _refresh() async {
    String? firstErr;
    Future<void> step(Future<void> Function() f) async { try{ await f(); }catch(e){ firstErr??=_errMsg(e); } }
    await step(_loadRole);
    await step(() async {
      final s=await sb.from('app_settings').select('data').eq('id',1).maybeSingle();
      if(s!=null && s['data'] is Map && (s['data'] as Map).isNotEmpty) settings=Settings.fromJson(Map<String,dynamic>.from(s['data'] as Map));
    });
    await step(() async {
      final pr=await sb.from('products').select().order('created_at');
      products=(pr as List).map((e)=>Product.fromDb(Map<String,dynamic>.from(e as Map))).toList();
    });
    if(isStaff){
      await step(() async { final cu=await sb.from('customers').select().order('created_at'); customers=(cu as List).map((e)=>Customer.fromDb(Map<String,dynamic>.from(e as Map))).toList(); });
      await step(() async { final tx=await sb.from('transactions').select().order('created_at',ascending:false).limit(300); txs=(tx as List).map((e)=>Tx.fromDb(Map<String,dynamic>.from(e as Map))).toList(); });
      await step(() async { final od=await sb.from('orders').select('*, order_items(name,qty,price)').order('created_at',ascending:false).limit(50); orders=(od as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList(); });
    } else { customers=[]; txs=[]; orders=[]; }
    await _cache();
    loadError=firstErr; loading=false;
    if(firstErr!=null) toast(firstErr!);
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

  Widget _brandLogo({double size=26,bool circle=false}){
    final hasUrl=settings.logoUrl.trim().isNotEmpty;
    final child=hasUrl
      ? Image.network(settings.logoUrl.trim(),fit:BoxFit.cover,errorBuilder:(c,e,s)=>Text(settings.logoEmoji,style:TextStyle(fontSize:size)))
      : Center(child:Text(settings.logoEmoji,style:TextStyle(fontSize:size)));
    if(!circle) return SizedBox(width:size+6,height:size+6,child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Center(child:child)));
    return ClipOval(child:Container(width:size*2,height:size*2,color:Colors.white,child:child));
  }

  Future<void> _pickAndUploadAvatar({String? targetUserId}) async {
    final uid=targetUserId??sb.auth.currentUser?.id;
    if(uid==null){ toast(tr('سجّل الدخول أولاً','Connectez-vous d abord','Sign in first')); return; }
    final src=await showModalBottomSheet<ImageSource>(context:ctx,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.photo_camera),title:Text(tr('التقاط صورة','Prendre une photo','Take a photo')),onTap:()=>Navigator.pop(c,ImageSource.camera)),
      ListTile(leading:const Icon(Icons.photo_library),title:Text(tr('اختيار من المعرض أو شعار','Galerie ou logo','Gallery or logo')),onTap:()=>Navigator.pop(c,ImageSource.gallery)),
    ])));
    if(src==null) return;
    try{
      final x=await ImagePicker().pickImage(source:src,maxWidth:800,maxHeight:800,imageQuality:80);
      if(x==null) return;
      toast(tr('جاري رفع الصورة...','Telechargement...','Uploading photo...'));
      final bytes=await x.readAsBytes();
      final path='$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await sb.storage.from('avatars').uploadBinary(path,bytes,fileOptions:const FileOptions(contentType:'image/jpeg',upsert:true));
      final url=sb.storage.from('avatars').getPublicUrl(path);
      await sb.from('profiles').update({'avatar_url':url}).eq('id',uid);
      if(uid==sb.auth.currentUser?.id){
        setState(()=>userAvatar=url);
        final p=await SharedPreferences.getInstance(); await p.setString('c_avatar',url);
      }
      toast(tr('تم تحديث الصورة بنجاح','Photo mise a jour','Photo updated'));
    }catch(e){ _err(e); }
  }

  Future<void> _pickAndUploadStoreLogo() async {
    if(!isAdmin) return;
    final src=await showModalBottomSheet<ImageSource>(context:ctx,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.photo_camera),title:Text(tr('التقاط شعار','Prendre une photo','Take a photo')),onTap:()=>Navigator.pop(c,ImageSource.camera)),
      ListTile(leading:const Icon(Icons.photo_library),title:Text(tr('اختيار شعار من المعرض','Logo depuis la galerie','Choose logo from gallery')),onTap:()=>Navigator.pop(c,ImageSource.gallery)),
    ])));
    if(src==null) return;
    try{
      final x=await ImagePicker().pickImage(source:src,maxWidth:800,maxHeight:800,imageQuality:85);
      if(x==null) return;
      toast(tr('جاري رفع الشعار...','Telechargement du logo...','Uploading logo...'));
      final bytes=await x.readAsBytes();
      final path='store/logo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await sb.storage.from('avatars').uploadBinary(path,bytes,fileOptions:const FileOptions(contentType:'image/jpeg',upsert:true));
      final url=sb.storage.from('avatars').getPublicUrl(path);
      setState(()=>settings.logoUrl=url);
      await _save();
      toast(tr('تم تحديث شعار المتجر','Logo mis a jour','Store logo updated'));
    }catch(e){ _err(e); }
  }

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

  Future<void> openWhats(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${tr('المبلغ:','Montant:','Amount:')} ${c.debt} $cur'); final uri=Uri.parse('https://wa.me/${c.phone}?text=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> openSms(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${tr('المبلغ:','Montant:','Amount:')} ${c.debt} $cur'); final uri=Uri.parse('sms:${c.phone}?body=$msg'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); }
  Future<void> backupGmail() async { final summary='${tr('مكتبة العدي - نسخة احتياطية','Librairie Aladdy - Sauvegarde','Aladdy Library - Backup')}\n${tr('المنتجات','Produits','Products')}: ${products.length}\n${tr('الزبناء','Clients','Customers')}: ${customers.length}\n${tr('الديون','Dettes','Debts')}: $totalDebt\n${tr('المداخيل','Revenus','Income')}: $income\n${tr('المصاريف','Depenses','Expenses')}: $expense\n${tr('المنتجات','Produits','Products')}: ${products.map((e)=>'${pName(e)} - ${e.price}').join(', ')}\n${tr('الزبناء','Clients','Customers')}: ${customers.map((e)=>'${e.name} - ${e.debt}').join(', ')}'; final uri=Uri.parse('https://mail.google.com/mail/?view=cm&fs=1&to=${settings.gmail}&su=${Uri.encodeComponent(tr('نسخة احتياطية - مكتبة العدي','Sauvegarde - Librairie Aladdy','Backup - Aladdy Library'))}&body=${Uri.encodeComponent(summary)}'); if(await canLaunchUrl(uri)) await launchUrl(uri,mode:LaunchMode.externalApplication); else toast(tr('أدخل Gmail في المشرف العام أولا','Entrez Gmail dans Admin','Enter Gmail in Super Admin first')); }

  @override Widget build(BuildContext context){
    final pages=<int>[0,if(isManager)1,if(isStaff)2,if(isAdmin)3];
    if(!pages.contains(tab)) tab=0;
    final navItems=[
      BottomNavigationBarItem(icon:const Icon(Icons.storefront_outlined),activeIcon:const Icon(Icons.storefront),label:tr('المتجر','Boutique','Store')),
      BottomNavigationBarItem(icon:const Icon(Icons.inventory_2_outlined),activeIcon:const Icon(Icons.inventory_2),label:tr('لوحة المدير','Admin','Manager')),
      BottomNavigationBarItem(icon:const Icon(Icons.receipt_long_outlined),activeIcon:const Icon(Icons.receipt_long),label:tr('التسيير','Gestion','Management')),
      BottomNavigationBarItem(icon:const Icon(Icons.admin_panel_settings_outlined),activeIcon:const Icon(Icons.admin_panel_settings),label:tr('المشرف العام','Super Admin','Super Admin')),
    ];
    return Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr, child: MaterialApp(
      debugShowCheckedModeBanner:false, navigatorKey:navKey, scaffoldMessengerKey:msgKey,
      title: lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn),
      theme: ThemeData(primaryColor:settings.mainColor,scaffoldBackgroundColor:settings.bgColor,colorScheme:ColorScheme.fromSeed(seedColor:settings.mainColor,brightness:Brightness.light),useMaterial3:true,textTheme:TextTheme(bodyMedium:TextStyle(fontSize:settings.fontSize,color:settings.textColor),bodyLarge:TextStyle(fontSize:settings.fontSize+2,color:settings.textColor),titleMedium:TextStyle(color:settings.textColor),titleLarge:TextStyle(color:settings.textColor),labelLarge:TextStyle(color:settings.textColor)),
        cardTheme:CardTheme(color:Colors.white,elevation:1.5,shadowColor:Colors.black12,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),
        elevatedButtonTheme:ElevatedButtonThemeData(style:ElevatedButton.styleFrom(backgroundColor:settings.mainColor,foregroundColor:Colors.white,elevation:0,padding:const EdgeInsets.symmetric(horizontal:18,vertical:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),textStyle:const TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
        inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)),
        chipTheme:ChipThemeData(backgroundColor:Colors.white,selectedColor:settings.accentColor,labelStyle:TextStyle(fontWeight:FontWeight.bold,color:settings.textColor),secondaryLabelStyle:const TextStyle(fontWeight:FontWeight.bold,color:Colors.white),checkmarkColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),side:BorderSide.none))),
      home: Scaffold(
        appBar: AppBar(elevation:0,backgroundColor:settings.mainColor,foregroundColor:Colors.white,flexibleSpace:Container(decoration:BoxDecoration(gradient:LinearGradient(colors:[settings.mainColor,const Color(0xFF00B4DB)],begin:Alignment.centerRight,end:Alignment.centerLeft))),title:Row(children:[_brandLogo(size:24),const SizedBox(width:8),Expanded(child:Text(lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn),maxLines:1,overflow:TextOverflow.ellipsis))]),actions:[
          TextButton(onPressed:(){setState(()=>lang=(lang+1)%3); _save();},child:Text(lang==0?'FR':(lang==1?'EN':'عربي'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
          IconButton(
            tooltip:loggedIn?tr('حسابي','Mon compte','My account'):tr('تسجيل الدخول','Connexion','Sign in'),
            onPressed:loggedIn?_accountDialog:_authDialog,
            icon:!loggedIn
              ?const Icon(Icons.login)
              :(userAvatar.isNotEmpty
                ?CircleAvatar(radius:16,backgroundImage:NetworkImage(userAvatar))
                :const Icon(Icons.account_circle)),
          ),
        ]),
        body: tab==0?_store():(tab==1?_adminProducts():(tab==2?_manage():_adminSettings())),
        bottomNavigationBar: pages.length<2?null:BottomNavigationBar(currentIndex:pages.indexOf(tab),onTap:(i)=>setState(()=>tab=pages[i]),backgroundColor:Colors.white,elevation:8,selectedItemColor:const Color(0xFF111111),unselectedItemColor:const Color(0xFF757575),selectedLabelStyle:const TextStyle(fontWeight:FontWeight.bold,fontSize:12.5),type:BottomNavigationBarType.fixed,items:pages.map((i)=>navItems[i]).toList()),
        floatingActionButton: tab==0?FloatingActionButton.extended(backgroundColor:const Color(0xFF111111),foregroundColor:const Color(0xFFFFC107),onPressed:()=>_openCart(),icon:const Icon(Icons.shopping_cart),label:Text('${tr('السلة','Panier','Cart')} • ${_fmt(cartTotal)} $cur',style:const TextStyle(fontWeight:FontWeight.bold))):null,
      ),
    )); 
  }

  // ===================== واجهة المتجر (أسلوب AliExpress) =====================
  final _bannerCtl=PageController(viewportFraction:0.92); Timer? _bannerTimer; int _bannerIdx=0;
  String? loadError; bool loading=true;

  String _fmt(double v)=>v==v.roundToDouble()?v.toStringAsFixed(0):v.toStringAsFixed(2);

  Widget _badge(String s)=>Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:2),decoration:BoxDecoration(color:const Color(0xFFE53935),borderRadius:BorderRadius.circular(6)),child:Text(s,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:11)));
  Widget _pill(String s,Color c)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),decoration:BoxDecoration(color:c.withOpacity(0.12),borderRadius:BorderRadius.circular(20)),child:Text(s,style:TextStyle(color:c,fontSize:12.5,fontWeight:FontWeight.w600)));

  void _addToCart(Product p,[int q=1]){
    final have=cart[p.id]??0;
    if(have+q>p.stock){ toast('${tr('الكمية المتاحة:','Stock disponible:','Available:')} ${p.stock}'); return; }
    setState(()=>cart[p.id]=have+q);
    toast(tr('أضيف للسلة','Ajoute au panier','Added to cart'));
  }
  Future<void> _toggleFav(Product p) async {
    setState((){ if(!fav.remove(p.id)) fav.add(p.id); });
    try{ final sp=await SharedPreferences.getInstance(); await sp.setStringList('fav',fav.toList()); }catch(_){}
  }

  Widget _searchBar()=>Padding(
    padding:const EdgeInsets.fromLTRB(12,10,12,6),
    child:Container(
      height:44,
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(24),border:Border.all(color:const Color(0xFF1A1A1A),width:1.6)),
      child:Row(children:[
        const SizedBox(width:12),
        Icon(Icons.camera_alt_outlined,color:Colors.grey.shade700,size:20),
        Expanded(child:TextField(onChanged:(v)=>setState(()=>search=v),decoration:InputDecoration(hintText:tr('ابحث في مكتبة العدي...','Rechercher un produit...','Search for a product...'),border:InputBorder.none,enabledBorder:InputBorder.none,focusedBorder:InputBorder.none,filled:false,isDense:true,contentPadding:const EdgeInsets.symmetric(horizontal:10,vertical:10)))),
        Container(margin:const EdgeInsets.all(3),padding:const EdgeInsets.symmetric(horizontal:18),height:double.infinity,decoration:BoxDecoration(color:const Color(0xFF1A1A1A),borderRadius:BorderRadius.circular(20)),child:const Icon(Icons.search,color:Colors.white,size:20)),
      ]),
    ),
  );

  Widget _doubleDealsRow(){
    final deals=products.where((p)=>p.available&&p.discountPct>0).toList();
    final first=deals.isNotEmpty?deals.first:(products.isNotEmpty?products.first:null);
    final second=deals.length>1?deals[1]:(products.length>1?products[1]:first);

    Widget promoCard(String title,String sub,Color bg,Color titleCol,Product? p,VoidCallback onTap)=>Expanded(
      child:GestureDetector(onTap:onTap,child:Container(
        padding:const EdgeInsets.all(10),
        decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0x14000000))),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(title,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:15.5,fontWeight:FontWeight.w900,color:titleCol)),
          Text(sub,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11.5,color:Color(0xFFE53935),fontWeight:FontWeight.w700)),
          const SizedBox(height:8),
          if(p!=null) ...[
            SizedBox(height:112,child:Stack(children:[
              Positioned.fill(child:_prodImage(p,112,42,radius:10)),
              if(p.discountPct>0) Positioned(top:6,left:6,child:_badge('-${p.discountPct}%')),
            ])),
            const SizedBox(height:6),
            Row(crossAxisAlignment:CrossAxisAlignment.baseline,textBaseline:TextBaseline.alphabetic,children:[
              Text('${_fmt(p.price)} $cur',style:const TextStyle(fontSize:15,fontWeight:FontWeight.w900,color:Color(0xFFE53935))),
              const SizedBox(width:4),
              if(p.oldPrice!=null&&p.oldPrice!>p.price) Expanded(child:Text(_fmt(p.oldPrice!),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10.5,color:Colors.grey,decoration:TextDecoration.lineThrough))),
            ]),
          ],
        ]),
      )),
    );

    return Padding(
      padding:const EdgeInsets.fromLTRB(10,4,10,4),
      child:Row(children:[
        promoCard(tr('عروض اليوم','Offres groupées','Bundle deals'),tr('خصومات حصرية ›','Dès prix réduit ›','Save more ›'),const Color(0xFFFFF7E6),const Color(0xFF4A2500),first,()=>setState(()=>filterCat='__deals__')),
        const SizedBox(width:8),
        promoCard(tr('الأكثر طلباً','Deal du Jour','Super Deals'),tr('كمية محدودة ›','Jusqu\'à -50% ›','Limited stock ›'),Colors.white,const Color(0xFF1A1A1A),second,()=>setState(()=>filterCat='الكل')),
      ]),
    );
  }

  Widget _categoryRow(){
    final cats=['الكل','__deals__','__fav__',...settings.categories.where((c)=>isStaff||products.any((p)=>p.available&&p.cat==c))];
    return SizedBox(height:92,child:ListView.builder(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8),itemCount:cats.length,itemBuilder:(c,i){
      final k=cats[i]; final sel=filterCat==k;
      final emoji=k=='الكل'?'🏬':(k=='__deals__'?'🔥':(k=='__fav__'?'❤️':(settings.catIcons[k]??'🛍️')));
      final label=k=='__deals__'?tr('تخفيضات','Promos','Deals'):(k=='__fav__'?tr('المفضلة','Favoris','Favorites'):catTr(k));
      final col=k=='الكل'?const Color(0xFF1A1A1A):(k=='__deals__'?const Color(0xFFE53935):(k=='__fav__'?const Color(0xFFE91E63):catColor(k)));
      return GestureDetector(onTap:()=>setState(()=>filterCat=k),child:Container(width:76,margin:const EdgeInsets.symmetric(horizontal:3),child:Column(children:[
        const SizedBox(height:6),
        AnimatedContainer(duration:const Duration(milliseconds:200),width:52,height:52,decoration:BoxDecoration(color:col.withOpacity(sel?0.22:0.10),shape:BoxShape.circle,border:Border.all(color:sel?col:Colors.transparent,width:2)),child:Center(child:Text(emoji,style:const TextStyle(fontSize:25)))),
        const SizedBox(height:4),
        Text(label,maxLines:1,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:TextStyle(fontSize:11.5,fontWeight:sel?FontWeight.bold:FontWeight.w500,color:sel?col:settings.textColor)),
      ])));
    }));
  }

  Widget _hSection(String title,List<Product> items,{VoidCallback? onMore})=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Padding(padding:const EdgeInsets.fromLTRB(14,12,14,6),child:Row(children:[
      Expanded(child:Text(title,style:const TextStyle(fontSize:17.5,fontWeight:FontWeight.w900))),
      if(onMore!=null) GestureDetector(onTap:onMore,child:Text(tr('عرض الكل ›','Voir tout ›','See all ›'),style:TextStyle(color:settings.accentColor,fontWeight:FontWeight.bold))),
    ])),
    SizedBox(height:190,child:ListView.builder(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),itemCount:items.length,itemBuilder:(c,i)=>_miniCard(items[i]))),
  ]);

  Widget _miniCard(Product p)=>GestureDetector(onTap:()=>_productDetails(p),child:Container(width:126,margin:const EdgeInsets.symmetric(horizontal:4),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Stack(children:[_prodImage(p,120,40,radius:10),if(p.discountPct>0) Positioned(top:6,left:6,child:_badge('-${p.discountPct}%'))]),
    const SizedBox(height:5),
    Text(pName(p),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12.5)),
    Text('${_fmt(p.price)} $cur',style:const TextStyle(fontSize:15,fontWeight:FontWeight.w900,color:Color(0xFF111111))),
    if(p.oldPrice!=null&&p.oldPrice!>p.price) Text(_fmt(p.oldPrice!),style:const TextStyle(fontSize:10.5,color:Colors.grey,decoration:TextDecoration.lineThrough)),
  ])));

  Widget _productCard(Product p){
    final isFav=fav.contains(p.id); final acc=settings.accentColor; final out=p.stock<=0;
    return Card(clipBehavior:Clip.antiAlias,elevation:0.8,color:Colors.white,margin:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),child:InkWell(onTap:()=>_productDetails(p),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      AspectRatio(aspectRatio:1,child:Stack(children:[
        Positioned.fill(child:_prodImage(p,280,52,radius:0)),
        if(p.discountPct>0) Positioned(top:6,left:6,child:_badge('-${p.discountPct}%')),
        Positioned(top:6,right:6,child:InkWell(onTap:()=>_toggleFav(p),child:Container(padding:const EdgeInsets.all(5),decoration:const BoxDecoration(color:Color(0xCCFFFFFF),shape:BoxShape.circle),child:Icon(isFav?Icons.favorite:Icons.favorite_border,size:16,color:isFav?const Color(0xFFE91E63):Colors.black54)))),
      ])),
      Expanded(child:Padding(padding:const EdgeInsets.fromLTRB(8,6,8,8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        Text(pName(p),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12.5,height:1.25,color:Color(0xFF222222))),
        Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
            Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.baseline,textBaseline:TextBaseline.alphabetic,children:[
              Text(_fmt(p.price),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w900,color:Color(0xFF111111))),
              const SizedBox(width:2),
              Text(cur,style:const TextStyle(fontSize:11,fontWeight:FontWeight.bold,color:Color(0xFF111111))),
            ])),
            InkWell(onTap:out?null:()=>_addToCart(p),child:Container(width:30,height:30,decoration:BoxDecoration(color:out?Colors.grey:acc,shape:BoxShape.circle),child:const Icon(Icons.add_shopping_cart,color:Colors.white,size:15))),
          ]),
          if(p.oldPrice!=null&&p.oldPrice!>p.price) Text('${_fmt(p.oldPrice!)} $cur',style:const TextStyle(fontSize:10.5,color:Colors.grey,decoration:TextDecoration.lineThrough)),
        ]),
      ]))),
    ])));
  }

  Widget _emptyState()=>Padding(padding:const EdgeInsets.all(32),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    if(loading) const CircularProgressIndicator() else Icon(loadError!=null?Icons.cloud_off:Icons.search_off,size:56,color:Colors.grey),
    const SizedBox(height:12),
    Text(loading?tr('جاري تحميل المنتجات...','Chargement...','Loading products...'):((loadError!=null&&products.isEmpty)?loadError!:tr('لا توجد منتجات','Aucun produit','No products found')),textAlign:TextAlign.center),
    if(!loading&&(loadError!=null||products.isEmpty)) Padding(padding:const EdgeInsets.only(top:12),child:ElevatedButton.icon(onPressed:_refresh,icon:const Icon(Icons.refresh),label:Text(tr('إعادة المحاولة','Reessayer','Retry')))),
  ]));

  Widget _storeFooter()=>Padding(padding:const EdgeInsets.fromLTRB(12,16,12,110),child:Column(children:[
    const Divider(),
    Row(mainAxisAlignment:MainAxisAlignment.center,children:[
      IconButton(icon:const Icon(Icons.facebook,color:Color(0xFF1877F2),size:30),tooltip:'Facebook',onPressed:()=>openLink(settings.facebook)),
      IconButton(icon:const Icon(Icons.music_note,size:28),tooltip:'TikTok',onPressed:()=>openLink(settings.tiktok)),
      IconButton(icon:const Icon(Icons.camera_alt,color:Color(0xFFE1306C),size:28),tooltip:'Instagram',onPressed:()=>openLink(settings.instagram)),
    ]),
    OutlinedButton.icon(onPressed:()=>shareCampaign(null),icon:const Icon(Icons.share),label:Text(tr('مشاركة المتجر','Partager la boutique','Share the store'))),
    const SizedBox(height:8),
    Text('${settings.address} • ${settings.hours}',textAlign:TextAlign.center,style:const TextStyle(color:Colors.grey,fontSize:12.5)),
  ]));

  Widget _store(){
    var list=products.where((p)=>p.available).toList();
    if(filterCat=='__fav__') list=list.where((p)=>fav.contains(p.id)).toList();
    else if(filterCat=='__deals__') list=list.where((p)=>p.discountPct>0).toList();
    else if(filterCat!='الكل') list=list.where((p)=>p.cat==filterCat).toList();
    if(search.isNotEmpty){ final q=search.toLowerCase(); list=list.where((p)=>p.nameAr.contains(search)||p.nameFr.toLowerCase().contains(q)||p.nameEn.toLowerCase().contains(q)).toList(); }
    final browsing=filterCat=='الكل'&&search.isEmpty;
    final deals=products.where((p)=>p.available&&p.discountPct>0).toList();
    final newest=products.where((p)=>p.available).toList().reversed.take(8).toList();
    final gridTitle=search.isNotEmpty?tr('نتائج البحث','Resultats','Search results'):(filterCat=='__deals__'?tr('🔥 التخفيضات','🔥 Promotions','🔥 Deals'):(filterCat=='__fav__'?tr('❤️ المفضلة','❤️ Favoris','❤️ Favorites'):(filterCat=='الكل'?tr('✨ منتجات مختارة لك','✨ Selection pour vous','✨ Picked for you'):catTr(filterCat))));
    return RefreshIndicator(onRefresh:_refresh,child:CustomScrollView(physics:const AlwaysScrollableScrollPhysics(),slivers:[
      SliverToBoxAdapter(child:_searchBar()),
      if(browsing) SliverToBoxAdapter(child:_doubleDealsRow()),
      SliverToBoxAdapter(child:_categoryRow()),
      if(browsing&&deals.isNotEmpty) SliverToBoxAdapter(child:_hSection(tr('🔥 عروض اليوم','🔥 Offres du jour','🔥 Today deals'),deals,onMore:()=>setState(()=>filterCat='__deals__'))),
      if(browsing&&newest.length>2) SliverToBoxAdapter(child:_hSection(tr('✨ وصل حديثا','✨ Nouveautes','✨ New arrivals'),newest)),
      SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(14,12,14,8),child:Text(gridTitle,style:const TextStyle(fontSize:17.5,fontWeight:FontWeight.w900)))),
      if(list.isEmpty) SliverFillRemaining(hasScrollBody:false,child:_emptyState())
      else SliverPadding(padding:const EdgeInsets.fromLTRB(10,0,10,84),sliver:SliverGrid(gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:0.62,crossAxisSpacing:8,mainAxisSpacing:8),delegate:SliverChildBuilderDelegate((c,i)=>_productCard(list[i]),childCount:list.length))),
      if(list.isNotEmpty) SliverToBoxAdapter(child:_storeFooter()),
    ]));
  }

  void _productDetails(Product p){
    var qty=1;
    showModalBottomSheet(context:ctx,isScrollControlled:true,backgroundColor:Colors.transparent,builder:(c)=>StatefulBuilder(builder:(c,setS){
      final disc=p.discountPct; final acc=settings.accentColor;
      return Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:Container(
        height:MediaQuery.of(c).size.height*0.88,
        decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(24))),
        child:ClipRRect(borderRadius:const BorderRadius.vertical(top:Radius.circular(24)),child:Column(children:[
          Expanded(child:ListView(padding:EdgeInsets.zero,children:[
            Stack(children:[
              SizedBox(height:300,child:_prodImage(p,300,110,radius:0)),
              Positioned(top:10,left:10,child:CircleAvatar(backgroundColor:Colors.white,child:IconButton(icon:const Icon(Icons.close),onPressed:()=>Navigator.pop(c)))),
              Positioned(top:10,right:10,child:CircleAvatar(backgroundColor:Colors.white,child:IconButton(icon:Icon(fav.contains(p.id)?Icons.favorite:Icons.favorite_border,color:const Color(0xFFE91E63)),onPressed:(){ _toggleFav(p); setS((){}); }))),
              if(disc>0) Positioned(bottom:10,left:10,child:_badge('-$disc%')),
            ]),
            Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
                Text('${_fmt(p.price)} $cur',style:TextStyle(fontSize:26,fontWeight:FontWeight.bold,color:acc)),
                const SizedBox(width:10),
                if(p.oldPrice!=null&&p.oldPrice!>p.price) Text('${_fmt(p.oldPrice!)} $cur',style:const TextStyle(fontSize:15,color:Colors.grey,decoration:TextDecoration.lineThrough)),
              ]),
              const SizedBox(height:8),
              Text(pName(p),style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
              const SizedBox(height:8),
              Wrap(spacing:8,runSpacing:6,children:[
                _pill(catTr(p.cat),catColor(p.cat)),
                _pill(p.stock>0?(p.stock<=5?'${tr('بقي','Plus que','Only')} ${p.stock} ${tr('فقط','','left')}':tr('متوفر','En stock','In stock')):tr('نفد المخزون','Epuise','Out of stock'),p.stock>0?(p.stock<=5?const Color(0xFFFB8C00):const Color(0xFF2E7D32)):const Color(0xFFE53935)),
                _pill(tr('🚚 توصيل متاح','🚚 Livraison','🚚 Delivery'),const Color(0xFF0091EA)),
                _pill(tr('💵 الدفع عند الاستلام','💵 Paiement a la livraison','💵 Cash on delivery'),const Color(0xFF00897B)),
              ]),
              if(pDesc(p).trim().isNotEmpty) ...[
                const SizedBox(height:14),
                Text(tr('الوصف','Description','Description'),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
                const SizedBox(height:4),
                Text(pDesc(p),style:const TextStyle(height:1.5)),
              ],
            ])),
          ])),
          SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(12,8,12,12),child:Row(children:[
            Container(decoration:BoxDecoration(border:Border.all(color:Colors.grey.shade300),borderRadius:BorderRadius.circular(24)),child:Row(children:[
              IconButton(icon:const Icon(Icons.remove),onPressed:qty>1?()=>setS(()=>qty--):null),
              Text('$qty',style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
              IconButton(icon:const Icon(Icons.add),onPressed:qty<p.stock?()=>setS(()=>qty++):null),
            ])),
            const SizedBox(width:4),
            IconButton(icon:const Icon(Icons.share),onPressed:()=>shareCampaign(p)),
            Expanded(child:SizedBox(height:50,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:acc,foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(26))),onPressed:p.stock<=0?null:(){ _addToCart(p,qty); Navigator.pop(c); },child:Text(p.stock<=0?tr('نفد المخزون','Epuise','Out of stock'):tr('أضف للسلة','Ajouter au panier','Add to cart'),style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold))))),
          ]))),
        ])),
      ));
    }));
  }
  void _openCart(){ showModalBottomSheet(context:ctx,builder:(c)=>StatefulBuilder(builder:(c,setS)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(tr('السلة','Panier','Cart'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),...cart.entries.where((e)=>products.any((x)=>x.id==e.key)).map((e){ final p=products.firstWhere((x)=>x.id==e.key); return ListTile(title:Text(pName(p)),subtitle:Text('${p.price} x ${e.value}'),trailing:IconButton(icon:const Icon(Icons.delete),onPressed:(){setState(()=>cart.remove(e.key)); setS((){});}));}),Text('${tr('المجموع:','Total:','Total:')} ${_fmt(cartTotal)} $cur',style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),Row(children:[Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(false);},child:Text(isStaff?tr('دفع فوري','Paiement','Pay now'):tr('تأكيد الطلب - الدفع عند الاستلام','Confirmer - paiement a la livraison','Confirm order - cash on delivery')))),if(isStaff)...[const SizedBox(width:8),Expanded(child:ElevatedButton(onPressed:(){Navigator.pop(c); checkout(true);},child:Text(tr('دين على زبون','Dette client','Customer debt'))))]])])))); }

  Widget _adminProducts(){
    final low=products.where((p)=>p.stock>0&&p.stock<=5).length; final out=products.where((p)=>p.stock<=0).length;
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(12,12,12,4),child:Row(children:[
        _statChip(Icons.inventory_2_outlined,'${products.length}',tr('منتج','Produits','Products'),settings.mainColor),
        const SizedBox(width:8),
        _statChip(Icons.warning_amber_rounded,'$low',tr('مخزون منخفض','Stock bas','Low stock'),const Color(0xFFFB8C00)),
        const SizedBox(width:8),
        _statChip(Icons.remove_shopping_cart_outlined,'$out',tr('نفد','Epuise','Out'),const Color(0xFFE53935)),
      ])),
      Padding(padding:const EdgeInsets.fromLTRB(12,6,12,6),child:SizedBox(width:double.infinity,height:50,child:ElevatedButton.icon(onPressed:()=>_openProductForm(null),icon:const Icon(Icons.add_circle_outline),label:Text(tr('إضافة منتج جديد','Ajouter un produit','Add new product'),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),style:ElevatedButton.styleFrom(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))))),
      Expanded(child:products.isEmpty?Center(child:Text(tr('لا توجد منتجات بعد','Aucun produit','No products yet'))):RefreshIndicator(onRefresh:_refresh,child:ListView.builder(padding:const EdgeInsets.fromLTRB(12,4,12,16),itemCount:products.length,itemBuilder:(c,i)=>_adminTile(products[i])))),
    ]);
  }

  Widget _statChip(IconData ic,String v,String l,Color c)=>Expanded(child:Container(padding:const EdgeInsets.symmetric(vertical:10,horizontal:6),decoration:BoxDecoration(color:c.withOpacity(0.1),borderRadius:BorderRadius.circular(14)),child:Column(children:[Icon(ic,color:c,size:22),const SizedBox(height:2),Text(v,style:TextStyle(fontWeight:FontWeight.bold,fontSize:18,color:c)),Text(l,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11.5,color:Colors.grey))])));

  Widget _adminTile(Product p){
    final sc=p.stock<=0?const Color(0xFFE53935):(p.stock<=5?const Color(0xFFFB8C00):const Color(0xFF2E7D32));
    return Card(margin:const EdgeInsets.only(bottom:10),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>_openProductForm(p),child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
      SizedBox(width:64,height:64,child:_prodImage(p,64,30,radius:12)),
      const SizedBox(width:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(pName(p),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:15.5)),
        const SizedBox(height:2),
        Text('${catTr(p.cat)} • ${_fmt(p.price)} $cur',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.grey,fontSize:13)),
        const SizedBox(height:5),
        Wrap(spacing:6,runSpacing:4,children:[_pill('${tr('المخزون:','Stock:','Stock:')} ${p.stock}',sc),if(p.discountPct>0) _badge('-${p.discountPct}%')]),
      ])),
      Column(mainAxisSize:MainAxisSize.min,children:[
        Switch(value:p.available,onChanged:(v)=>_setAvailable(p,v)),
        Text(p.available?tr('معروض','Visible','Visible'):tr('مخفي','Masque','Hidden'),style:const TextStyle(fontSize:11,color:Colors.grey)),
      ]),
      IconButton(icon:const Icon(Icons.delete_outline,color:Color(0xFFE53935)),tooltip:tr('حذف','Supprimer','Delete'),onPressed:()=>_deleteProduct(p)),
    ]))));
  }

  Future<void> _setAvailable(Product p,bool v) async {
    try{ await sb.from('products').update({'available':v}).eq('id',p.id); setState(()=>p.available=v); await _cache(); }catch(e){ _err(e); }
  }

  Future<void> _openProductForm(Product? p) async {
    final nav=navKey.currentState; if(nav==null) return;
    final ok=await nav.push<bool>(MaterialPageRoute(builder:(c)=>ProductFormPage(product:p,categories:settings.categories,tr:tr,catTr:catTr,lang:lang,mainColor:settings.mainColor,accentColor:settings.accentColor,onSave:(d,img)=>_saveProductForm(p,d,img))));
    if(ok==true) toast(tr('تم حفظ المنتج','Produit enregistre','Product saved'));
  }

  Future<String?> _saveProductForm(Product? p,Map<String,dynamic> data,Uint8List? img) async {
    try{
      String id; Map<String,dynamic> row;
      if(p==null){
        final icon=settings.catIcons[data['cat']]??'📦';
        row=Map<String,dynamic>.from(await sb.from('products').insert({...data,'icon':icon}).select().single());
        id=row['id'].toString();
      } else {
        row=Map<String,dynamic>.from(await sb.from('products').update(data).eq('id',p.id).select().single());
        id=p.id;
      }
      if(img!=null){
        final path='${id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await sb.storage.from('product-images').uploadBinary(path,img,fileOptions:const FileOptions(contentType:'image/jpeg'));
        final url=sb.storage.from('product-images').getPublicUrl(path);
        row=Map<String,dynamic>.from(await sb.from('products').update({'image_url':url}).eq('id',id).select().single());
      }
      final np=Product.fromDb(row);
      setState((){ final i=products.indexWhere((x)=>x.id==np.id); if(i>=0) products[i]=np; else products.add(np); });
      await _cache();
      return null;
    }catch(e){ return _errMsg(e); }
  }

  void _openTeam(){ navKey.currentState?.push(MaterialPageRoute(builder:(c)=>TeamPage(tr:tr,errText:_errMsg,lang:lang,mainColor:settings.mainColor,accentColor:settings.accentColor,onPickAvatar:(uid)=>_pickAndUploadAvatar(targetUserId:uid)))); }
  void _openAudit(){ navKey.currentState?.push(MaterialPageRoute(builder:(c)=>AuditPage(tr:tr,errText:_errMsg,lang:lang,mainColor:settings.mainColor))); }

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
  Future<void> _payDebt(Customer c) async { var amt=''; await showDialog(context:ctx,builder:(dlgCtx)=>AlertDialog(title:Text('${tr('سداد دين','Paiement dette','Pay debt')} - ${c.name}'),content:TextField(decoration:InputDecoration(labelText:tr('مبلغ السداد','Montant','Payment amount')),keyboardType:TextInputType.number,onChanged:(v)=>amt=v),actions:[TextButton(onPressed:(){ _payDebtDb(c,double.tryParse(amt)??0); Navigator.pop(dlgCtx);},child:Text(tr('تأكيد','Confirmer','Confirm')))])); }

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
      const SizedBox(height:6),
      Row(children:[
        _brandLogo(size:30,circle:true),
        const SizedBox(width:12),
        Expanded(child:ElevatedButton.icon(onPressed:_pickAndUploadStoreLogo,icon:const Icon(Icons.upload),label:Text(tr('رفع صورة شعار','Telecharger logo','Upload logo image')))),
        if(settings.logoUrl.trim().isNotEmpty) IconButton(icon:const Icon(Icons.delete_outline,color:Colors.red),tooltip:tr('إزالة الصورة','Supprimer','Remove'),onPressed:(){ setState(()=>settings.logoUrl=''); _save(); }),
      ]),
      const SizedBox(height:8),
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
    Card(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:ListTile(leading:Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:const Color(0xFF6A1B9A).withOpacity(0.12),shape:BoxShape.circle),child:const Icon(Icons.groups_2_outlined,color:Color(0xFF6A1B9A))),title:Text(tr('إدارة الفريق والصلاحيات','Equipe et permissions','Team and permissions'),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(tr('ترقية الحسابات وإيقافها: مشرف • مدير • مسيّر • عميل','Roles, promotion et suspension','Roles, promotion and suspension')),trailing:const Icon(Icons.arrow_forward_ios,size:16),onTap:_openTeam)),
    Card(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:ListTile(leading:Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:const Color(0xFF455A64).withOpacity(0.12),shape:BoxShape.circle),child:const Icon(Icons.history,color:Color(0xFF455A64))),title:Text(tr('سجل العمليات','Journal d activite','Activity log'),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(tr('من فعل ماذا ومتى (أسعار، حذف، طلبات، حسابات)','Qui a fait quoi et quand','Who did what and when')),trailing:const Icon(Icons.arrow_forward_ios,size:16),onTap:_openAudit)),
    Card(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:ListTile(leading:Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:const Color(0xFF0091EA).withOpacity(0.12),shape:BoxShape.circle),child:const Icon(Icons.mail_outline,color:Color(0xFF0091EA))),title:Text(tr('نسخة احتياطية عبر Gmail','Sauvegarde par Gmail','Gmail backup'),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(tr('إرسال ملخص البيانات إلى بريدك','Envoyer le resume a votre email','Email yourself a data summary')),trailing:const Icon(Icons.arrow_forward_ios,size:16),onTap:backupGmail)),
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.green.withOpacity(0.1),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('☁️ ${tr('متصل بقاعدة البيانات','Connecte a la base de donnees','Connected to the database')}',style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('البيانات محفوظة في السحابة ومتزامنة بين كل الأجهزة. عند انقطاع الإنترنت يعرض التطبيق آخر نسخة محفوظة.','Les donnees sont synchronisees dans le cloud.','Data is stored in the cloud and synced across devices. When offline the app shows the last saved copy.'))])),
    const SizedBox(height:8),
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.orange.withOpacity(0.1),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('▶️ ${tr('النشر على Google Play','Publication Google Play','Publish on Google Play')}',style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('1- اسم التطبيق ✅  2- الشعار ✅  3- الوصف  4- لقطات شاشة  5- سياسة الخصوصية  6- بريد الدعم','1- Nom ✅ 2- Logo ✅ 3- Description 4- Captures 5- Confidentialite 6- Support','1- App name 2- Logo 3- Description 4- Screenshots 5- Privacy policy 6- Support email'))])),
    const SizedBox(height:12), ElevatedButton(onPressed:(){ _save(); toast(tr('تم حفظ إعدادات المشرف','Parametres enregistres','Admin settings saved'));},child:Text(tr('حفظ كل الإعدادات','Enregistrer tout','Save all settings'))),
  ]); }
  Widget _swatches(Color current, Function(Color) onPick, {bool light=false}) {
    final cols = light
        ? [const Color(0xFFF4F7F6), Colors.white, const Color(0xFFFFF8E1), const Color(0xFFE3F2FD), const Color(0xFFFCE4EC), const Color(0xFFF1F8E9)]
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
  void renameCat(int i,String v){ v=v.trim(); if(v.isEmpty||settings.categories[i]==v) return; final old=settings.categories[i]; settings.categories[i]=v; for(final p in products) if(p.cat==old) p.cat=v; if(settings.catIcons.containsKey(old)) settings.catIcons[v]=settings.catIcons.remove(old)!; if(filterCat==old) filterCat=v; if(isManager) _enqueue(() async { await sb.from('products').update({'cat':v}).eq('cat',old); }); _save(); }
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
    await nav.push<bool>(MaterialPageRoute(builder:(c)=>AuthPage(tr:tr,errText:_errMsg,lang:lang,mainColor:settings.mainColor,accentColor:settings.accentColor,logo:settings.logoEmoji,logoUrl:settings.logoUrl,storeName:lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn))));
    await _refresh();
    if(loggedIn) toast('${tr('مرحبا','Bienvenue','Welcome')} ${userName.isEmpty?'':userName}');
  }

  void _accountDialog(){
    final u=sb.auth.currentUser;
    final rl={'admin':tr('مشرف عام','Super Admin','Super Admin'),'manager':tr('مدير','Gerant','Manager'),'accountant':tr('مسيّر','Gestionnaire','Operator'),'customer':tr('عميل','Client','Customer')}[role]??role;
    showDialog(context:ctx,builder:(c)=>AlertDialog(
      title:Row(children:[
        CircleAvatar(radius:22,backgroundColor:settings.mainColor.withOpacity(0.15),backgroundImage:userAvatar.isNotEmpty?NetworkImage(userAvatar):null,child:userAvatar.isEmpty?const Icon(Icons.person):null),
        const SizedBox(width:10),
        Expanded(child:Text(userName.isEmpty?(u?.email??''):userName,maxLines:1,overflow:TextOverflow.ellipsis)),
      ]),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('${u?.email??''}\n$rl'),
        const SizedBox(height:10),
        OutlinedButton.icon(onPressed:(){ Navigator.pop(c); _pickAndUploadAvatar(); },icon:const Icon(Icons.camera_alt_outlined),label:Text(tr('تغيير الصورة / الشعار','Changer photo / logo','Change photo / logo'))),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إغلاق','Fermer','Close'))),
        TextButton(onPressed:(){ Navigator.pop(c); _myOrders(); },child:Text(tr('طلباتي','Mes commandes','My orders'))),
        ElevatedButton(onPressed:() async { Navigator.pop(c); await sb.auth.signOut(); tab=0; await _refresh(); },child:Text(tr('تسجيل الخروج','Deconnexion','Sign out'))),
      ],
    ));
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
    final note=(o['note'] as String?)??'';
    final col=_statusColor(st);
    return Card(margin:const EdgeInsets.only(bottom:10),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:col.withOpacity(0.12),shape:BoxShape.circle),child:Icon(_statusIcon(st),color:col,size:22)),
        const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${_fmt((o['total'] as num).toDouble())} $cur',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
          Text('$date • $pay',style:const TextStyle(color:Colors.grey,fontSize:12.5)),
        ])),
        _pill(_statusTr(st),col),
        PopupMenuButton<String>(tooltip:tr('تغيير الحالة','Changer le statut','Change status'),icon:const Icon(Icons.more_vert),onSelected:(s)=>_setOrderStatus(o,s),itemBuilder:(c)=>_statuses.map((s)=>PopupMenuItem(value:s,child:Row(children:[Icon(_statusIcon(s),color:_statusColor(s),size:20),const SizedBox(width:8),Text(_statusTr(s))]))).toList()),
      ]),
      if(items.isNotEmpty) Padding(padding:const EdgeInsets.only(top:8),child:Text('🛒 $items',style:const TextStyle(fontSize:13.5))),
      if(note.isNotEmpty) Padding(padding:const EdgeInsets.only(top:4),child:Text('📍 $note',style:const TextStyle(fontSize:13,color:Colors.black54))),
    ])));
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
  final String logo, logoUrl, storeName;
  const AuthPage({super.key,required this.tr,required this.errText,required this.lang,required this.mainColor,required this.accentColor,required this.logo,this.logoUrl='',required this.storeName});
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
    final hasLogoUrl=widget.logoUrl.trim().isNotEmpty;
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
              Container(width:88,height:88,clipBehavior:Clip.antiAlias,decoration:const BoxDecoration(color:Colors.white,shape:BoxShape.circle,boxShadow:[BoxShadow(color:Color(0x33000000),blurRadius:16,offset:Offset(0,6))]),child:hasLogoUrl?Image.network(widget.logoUrl.trim(),fit:BoxFit.cover,errorBuilder:(c,e,s)=>Center(child:Text(widget.logo,style:const TextStyle(fontSize:46)))):Center(child:Text(widget.logo,style:const TextStyle(fontSize:46)))),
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

// ============================================================
// صفحة إضافة / تعديل منتج (صفحة كاملة)
// ============================================================
class ProductFormPage extends StatefulWidget {
  final Product? product;
  final List<String> categories;
  final String Function(String,String,[String?]) tr;
  final String Function(String) catTr;
  final int lang;
  final Color mainColor, accentColor;
  final Future<String?> Function(Map<String,dynamic> data, Uint8List? image) onSave;
  const ProductFormPage({super.key,this.product,required this.categories,required this.tr,required this.catTr,required this.lang,required this.mainColor,required this.accentColor,required this.onSave});
  @override State<ProductFormPage> createState()=>_ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _form=GlobalKey<FormState>();
  late final TextEditingController _nAr, _nFr, _nEn, _price, _old, _stock, _dAr, _dFr, _dEn;
  late String _cat; late bool _available;
  Uint8List? _img; bool _busy=false; String? _error;
  String t(String ar,String fr,[String? en])=>widget.tr(ar,fr,en);
  String _f(double v)=>v==v.roundToDouble()?v.toStringAsFixed(0):v.toStringAsFixed(2);

  @override void initState(){
    super.initState();
    final x=widget.product; final op=x?.oldPrice;
    _nAr=TextEditingController(text:x?.nameAr??''); _nFr=TextEditingController(text:x?.nameFr??''); _nEn=TextEditingController(text:x?.nameEn??'');
    _price=TextEditingController(text:x==null?'':_f(x.price)); _old=TextEditingController(text:op==null?'':_f(op)); _stock=TextEditingController(text:x==null?'20':x.stock.toString());
    _dAr=TextEditingController(text:x?.descAr??''); _dFr=TextEditingController(text:x?.descFr??''); _dEn=TextEditingController(text:x?.descEn??'');
    _cat=(x!=null&&x.cat.isNotEmpty)?x.cat:(widget.categories.isNotEmpty?widget.categories.first:'عام');
    _available=x?.available??true;
  }
  @override void dispose(){
    for(final c in [_nAr,_nFr,_nEn,_price,_old,_stock,_dAr,_dFr,_dEn]) c.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource s) async {
    try{
      final x=await ImagePicker().pickImage(source:s,maxWidth:1200,maxHeight:1200,imageQuality:82);
      if(x==null) return;
      final b=await x.readAsBytes();
      if(mounted) setState(()=>_img=b);
    }catch(e){ if(mounted) setState(()=>_error='$e'); }
  }

  Future<void> _save() async {
    if(!(_form.currentState?.validate()??false)){ setState(()=>_error=t('تحقق من الحقول المحددة بالأحمر','Verifiez les champs en rouge','Check the fields marked in red')); return; }
    setState((){ _busy=true; _error=null; });
    final nameAr=_nAr.text.trim();
    final data=<String,dynamic>{
      'name_ar':nameAr,
      'name_fr':_nFr.text.trim().isEmpty?nameAr:_nFr.text.trim(),
      'name_en':_nEn.text.trim(),
      'cat':_cat,
      'price':double.parse(_price.text.replaceAll(',','.')),
      'old_price':double.tryParse(_old.text.replaceAll(',','.')),
      'stock':int.tryParse(_stock.text.trim())??0,
      'available':_available,
      'desc_ar':_dAr.text.trim(),
      'desc_fr':_dFr.text.trim(),
      'desc_en':_dEn.text.trim(),
    };
    final err=await widget.onSave(data,_img);
    if(!mounted) return;
    if(err==null){ Navigator.pop(context,true); } else { setState((){ _busy=false; _error=err; }); }
  }

  InputDecoration _deco(String label,IconData icon){
    OutlineInputBorder b(Color c,double w)=>OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:w==0?BorderSide.none:BorderSide(color:c,width:w));
    return InputDecoration(labelText:label,prefixIcon:Icon(icon,color:widget.mainColor),filled:true,fillColor:const Color(0xFFF4F7F6),contentPadding:const EdgeInsets.symmetric(vertical:16,horizontal:12),border:b(Colors.transparent,0),enabledBorder:b(Colors.transparent,0),focusedBorder:b(widget.mainColor,1.6),errorBorder:b(const Color(0xFFE53935),1),focusedErrorBorder:b(const Color(0xFFE53935),1.6));
  }

  Widget _card(String title,IconData icon,List<Widget> children)=>Container(margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),boxShadow:const [BoxShadow(color:Color(0x14000000),blurRadius:12,offset:Offset(0,4))]),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[Icon(icon,color:widget.mainColor),const SizedBox(width:8),Text(title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))]),
    const SizedBox(height:14),
    ...children,
  ]));

  Widget _tf(TextEditingController c,String label,IconData ic,{bool req=false,TextInputType? kb,int lines=1,String? Function(String?)? validator,TextDirection? dir}){
    String? Function(String?)? v=validator;
    if(v==null&&req){ v=(String? s)=>(s==null||s.trim().isEmpty)?t('هذا الحقل مطلوب','Champ obligatoire','Required'):null; }
    return Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(controller:c,keyboardType:kb,maxLines:lines,textDirection:dir,decoration:_deco(label,ic),validator:v));
  }

  Widget _placeholder()=>Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.add_photo_alternate_outlined,size:56,color:widget.mainColor.withOpacity(0.6)),const SizedBox(height:6),Text(t('أضف صورة للمنتج','Ajoutez une photo','Add a product photo'),style:const TextStyle(color:Colors.grey))]));

  @override Widget build(BuildContext context){
    final x=widget.product;
    final url=x?.imageUrl;
    final hasUrl=url!=null&&url.isNotEmpty;
    final cats=<String>{...widget.categories,_cat}.toList();
    const num=TextInputType.numberWithOptions(decimal:true);
    return Directionality(textDirection:widget.lang==0?TextDirection.rtl:TextDirection.ltr,child:Scaffold(
      backgroundColor:const Color(0xFFF4F7F6),
      appBar:AppBar(title:Text(x==null?t('منتج جديد','Nouveau produit','New product'):t('تعديل المنتج','Modifier le produit','Edit product'))),
      body:Form(key:_form,child:ListView(padding:const EdgeInsets.fromLTRB(14,14,14,24),children:[
        if(_error!=null) Container(width:double.infinity,margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFFFEBEE),borderRadius:BorderRadius.circular(12)),child:Row(children:[const Icon(Icons.error_outline,color:Color(0xFFE53935)),const SizedBox(width:8),Expanded(child:Text(_error!,style:const TextStyle(color:Color(0xFFB71C1C))))])),
        _card(t('صورة المنتج','Photo du produit','Product photo'),Icons.photo_camera_outlined,[
          ClipRRect(borderRadius:BorderRadius.circular(16),child:Container(height:220,width:double.infinity,color:const Color(0xFFEFF3F2),child:_img!=null?Image.memory(_img!,fit:BoxFit.cover):(hasUrl?Image.network(url,fit:BoxFit.cover,errorBuilder:(c,e,s)=>_placeholder()):_placeholder()))),
          const SizedBox(height:10),
          Row(children:[
            Expanded(child:OutlinedButton.icon(onPressed:_busy?null:()=>_pick(ImageSource.camera),icon:const Icon(Icons.photo_camera),label:Text(t('التقاط صورة','Prendre une photo','Take photo')))),
            const SizedBox(width:10),
            Expanded(child:OutlinedButton.icon(onPressed:_busy?null:()=>_pick(ImageSource.gallery),icon:const Icon(Icons.photo_library),label:Text(t('من المعرض','Galerie','Gallery')))),
          ]),
        ]),
        _card(t('المعلومات الأساسية','Informations de base','Basic information'),Icons.info_outline,[
          _tf(_nAr,t('اسم المنتج بالعربية *','Nom (arabe) *','Name (Arabic) *'),Icons.label_outline,req:true),
          _tf(_nFr,t('الاسم بالفرنسية','Nom (francais)','Name (French)'),Icons.translate),
          _tf(_nEn,t('الاسم بالإنجليزية','Nom (anglais)','Name (English)'),Icons.language,dir:TextDirection.ltr),
          DropdownButtonFormField<String>(value:_cat,isExpanded:true,decoration:_deco(t('الصنف','Categorie','Category'),Icons.category_outlined),items:cats.map((c)=>DropdownMenuItem(value:c,child:Text(widget.catTr(c)))).toList(),onChanged:(v)=>setState(()=>_cat=v??_cat)),
        ]),
        _card(t('السعر والمخزون','Prix et stock','Price and stock'),Icons.sell_outlined,[
          _tf(_price,t('السعر *','Prix *','Price *'),Icons.payments_outlined,kb:num,dir:TextDirection.ltr,validator:(String? v){ final n=double.tryParse((v??'').replaceAll(',','.')); return (n==null||n<0)?t('أدخل سعرا صحيحا','Prix invalide','Enter a valid price'):null; }),
          _tf(_old,t('السعر قبل الخصم (اختياري)','Ancien prix (optionnel)','Old price (optional)'),Icons.local_offer_outlined,kb:num,dir:TextDirection.ltr,validator:(String? v){ final s=(v??'').trim(); if(s.isEmpty) return null; final o=double.tryParse(s.replaceAll(',','.')); final pr=double.tryParse(_price.text.replaceAll(',','.')); if(o==null) return t('رقم غير صحيح','Nombre invalide','Invalid number'); if(pr!=null&&o<=pr) return t('يجب أن يكون أكبر من السعر','Doit etre superieur au prix','Must be higher than the price'); return null; }),
          _tf(_stock,t('الكمية في المخزون *','Quantite en stock *','Stock quantity *'),Icons.inventory_2_outlined,kb:TextInputType.number,dir:TextDirection.ltr,validator:(String? v){ final n=int.tryParse((v??'').trim()); return (n==null||n<0)?t('أدخل كمية صحيحة','Quantite invalide','Enter a valid quantity'):null; }),
          SwitchListTile(contentPadding:EdgeInsets.zero,value:_available,onChanged:(v)=>setState(()=>_available=v),title:Text(t('معروض في المتجر','Visible dans la boutique','Visible in the store'),style:const TextStyle(fontWeight:FontWeight.w600)),subtitle:Text(_available?t('يراه الزبائن ويمكنهم شراؤه','Visible par les clients','Customers can see and buy it'):t('مخفي عن الزبائن','Masque aux clients','Hidden from customers'))),
        ]),
        _card(t('الوصف','Description','Description'),Icons.notes,[
          _tf(_dAr,t('الوصف بالعربية','Description (arabe)','Description (Arabic)'),Icons.subject,lines:3),
          _tf(_dFr,t('الوصف بالفرنسية','Description (francais)','Description (French)'),Icons.subject,lines:3),
          _tf(_dEn,t('الوصف بالإنجليزية','Description (anglais)','Description (English)'),Icons.subject,lines:3,dir:TextDirection.ltr),
        ]),
      ])),
      bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(14,8,14,12),child:SizedBox(height:54,child:ElevatedButton(
        onPressed:_busy?null:_save,
        style:ElevatedButton.styleFrom(backgroundColor:widget.mainColor,foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
        child:_busy?const SizedBox(width:24,height:24,child:CircularProgressIndicator(strokeWidth:2.5,color:Colors.white)):Row(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.check_circle_outline),const SizedBox(width:8),Text(t('حفظ المنتج','Enregistrer le produit','Save product'),style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold))]),
      )))),
    ));
  }
}

// ============================================================
// إدارة الفريق والصلاحيات (للمشرف العام فقط)
// ============================================================
class TeamPage extends StatefulWidget {
  final String Function(String,String,[String?]) tr;
  final String Function(Object) errText;
  final int lang;
  final Color mainColor, accentColor;
  final Future<void> Function(String userId)? onPickAvatar;
  const TeamPage({super.key,required this.tr,required this.errText,required this.lang,required this.mainColor,required this.accentColor,this.onPickAvatar});
  @override State<TeamPage> createState()=>_TeamPageState();
}

class _TeamPageState extends State<TeamPage> {
  List<Map<String,dynamic>> users=[]; bool loading=true; String? error; String filter='all'; String q='';
  static const _roles=['admin','manager','accountant','customer'];
  String t(String ar,String fr,[String? en])=>widget.tr(ar,fr,en);
  TextDirection get _dir=>widget.lang==0?TextDirection.rtl:TextDirection.ltr;
  String? get me=>sb.auth.currentUser?.id;
  String roleLabel(String r)=>{'admin':t('مشرف عام','Super Admin','Super Admin'),'manager':t('مدير','Gerant','Manager'),'accountant':t('مسيّر','Gestionnaire','Operator'),'customer':t('عميل','Client','Customer')}[r]??r;
  Color roleColor(String r)=>{'admin':const Color(0xFF6A1B9A),'manager':const Color(0xFF1565C0),'accountant':const Color(0xFFEF6C00),'customer':const Color(0xFF546E7A)}[r]??Colors.grey;

  @override void initState(){ super.initState(); _load(); }

  Future<void> _load() async {
    setState((){ loading=true; error=null; });
    try{
      final r=await sb.from('profiles').select('id,full_name,phone,email,role,active,avatar_url,created_at').order('created_at');
      users=(r as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
    }catch(e){ error=widget.errText(e); }
    if(mounted) setState(()=>loading=false);
  }

  void _snack(String m){ if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(m))); }

  Future<bool> _confirm(String msg) async {
    final r=await showDialog<bool>(context:context,builder:(c)=>Directionality(textDirection:_dir,child:AlertDialog(content:Text(msg),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(t('إلغاء','Annuler','Cancel'))),ElevatedButton(onPressed:()=>Navigator.pop(c,true),child:Text(t('تأكيد','Confirmer','Confirm')))])));
    return r==true;
  }

  Future<void> _setRole(Map<String,dynamic> u,String role) async {
    final name=((u['full_name']??'') as String).trim().isEmpty?(u['email']??'').toString():(u['full_name'] as String);
    if(!await _confirm('${t('تعيين','Definir','Set')} $name ${t('بصفة','comme','as')} ${roleLabel(role)}؟')) return;
    try{ await sb.rpc('admin_set_role',params:{'p_user':u['id'],'p_role':role}); if(mounted) setState(()=>u['role']=role); _snack(t('تم تحديث الصلاحية','Role mis a jour','Role updated')); }
    catch(e){ _snack(widget.errText(e)); }
  }

  Future<void> _setActive(Map<String,dynamic> u,bool a) async {
    final name=((u['full_name']??'') as String).trim().isEmpty?(u['email']??'').toString():(u['full_name'] as String);
    if(!await _confirm('${a?t('تفعيل حساب','Reactiver le compte de','Reactivate'):t('إيقاف حساب','Suspendre le compte de','Suspend')} $name؟')) return;
    try{ await sb.rpc('admin_set_active',params:{'p_user':u['id'],'p_active':a}); if(mounted) setState(()=>u['active']=a); _snack(a?t('تم تفعيل الحساب','Compte reactive','Account reactivated'):t('تم إيقاف الحساب','Compte suspendu','Account suspended')); }
    catch(e){ _snack(widget.errText(e)); }
  }

  Widget _pill(String s,Color c)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),decoration:BoxDecoration(color:c.withOpacity(0.12),borderRadius:BorderRadius.circular(20)),child:Text(s,style:TextStyle(color:c,fontSize:12,fontWeight:FontWeight.w600)));

  Widget _chip(String key,String label)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(label),selected:filter==key,onSelected:(_)=>setState(()=>filter=key)));

  Widget _userTile(Map<String,dynamic> u){
    final r=((u['role']??'customer') as String); final active=u['active']!=false; final isMe=u['id']==me;
    final name=((u['full_name']??'') as String).trim(); final email=((u['email']??'') as String); final phone=((u['phone']??'') as String);
    final avatarUrl=((u['avatar_url']??'') as String).trim();
    final col=roleColor(r);
    final initial=(name.isNotEmpty?name:(email.isNotEmpty?email:'?')).substring(0,1).toUpperCase();
    return Card(margin:const EdgeInsets.only(bottom:10),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[
      CircleAvatar(radius:24,backgroundColor:col.withOpacity(0.15),backgroundImage:avatarUrl.isNotEmpty?NetworkImage(avatarUrl):null,child:avatarUrl.isEmpty?Text(initial,style:TextStyle(color:col,fontWeight:FontWeight.bold,fontSize:18)):null),
      const SizedBox(width:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(name.isEmpty?email:name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:15.5)),
        if(name.isNotEmpty&&email.isNotEmpty) Text(email,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.grey,fontSize:12.5)),
        if(phone.isNotEmpty) Text(phone,style:const TextStyle(color:Colors.grey,fontSize:12.5)),
        const SizedBox(height:6),
        Wrap(spacing:6,runSpacing:4,children:[_pill(roleLabel(r),col),if(!active) _pill(t('موقوف','Suspendu','Suspended'),const Color(0xFFE53935)),if(isMe) _pill(t('أنت','Vous','You'),const Color(0xFF00897B))]),
      ])),
      PopupMenuButton<String>(tooltip:t('إجراءات','Actions','Actions'),onSelected:(v) async {
        if(v=='avatar'){
          if(widget.onPickAvatar!=null){ await widget.onPickAvatar!(u['id'].toString()); await _load(); }
        } else if(v=='toggle'){ _setActive(u,!active); }
        else { _setRole(u,v); }
      },itemBuilder:(c)=>[
        if(widget.onPickAvatar!=null) PopupMenuItem<String>(value:'avatar',child:Row(children:[const Icon(Icons.camera_alt_outlined,size:20),const SizedBox(width:8),Text(t('تغيير الصورة / الشعار','Changer photo / logo','Change photo / logo'))])),
        if(!isMe) ...[
          if(widget.onPickAvatar!=null) const PopupMenuDivider(),
          ..._roles.where((x)=>x!=r).map((x)=>PopupMenuItem<String>(value:x,child:Row(children:[Icon(Icons.verified_user_outlined,color:roleColor(x),size:20),const SizedBox(width:8),Text('${t('تعيين:','Definir:','Set as:')} ${roleLabel(x)}')]))),
          const PopupMenuDivider(),
          PopupMenuItem<String>(value:'toggle',child:Row(children:[Icon(active?Icons.block:Icons.check_circle_outline,color:active?const Color(0xFFE53935):const Color(0xFF2E7D32),size:20),const SizedBox(width:8),Text(active?t('إيقاف الحساب','Suspendre le compte','Suspend account'):t('تفعيل الحساب','Reactiver le compte','Reactivate account'))])),
        ],
      ]),
    ])));
  }

  @override Widget build(BuildContext context){
    final list=users.where((u){
      final s=u['active']!=false; final r=((u['role']??'customer') as String);
      if(filter=='staff'&&r=='customer') return false;
      if(filter=='customer'&&r!='customer') return false;
      if(filter=='suspended'&&s) return false;
      if(q.isNotEmpty){ final hay='${u['full_name']} ${u['email']} ${u['phone']}'.toLowerCase(); if(!hay.contains(q.toLowerCase())) return false; }
      return true;
    }).toList();
    return Directionality(textDirection:_dir,child:Scaffold(
      backgroundColor:const Color(0xFFF4F7F6),
      appBar:AppBar(title:Text(t('إدارة الفريق والصلاحيات','Equipe et permissions','Team and permissions')),actions:[IconButton(icon:const Icon(Icons.refresh),tooltip:t('تحديث','Actualiser','Refresh'),onPressed:_load)]),
      body:Column(children:[
        Container(margin:const EdgeInsets.fromLTRB(12,12,12,6),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFEDE7F6),borderRadius:BorderRadius.circular(14)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[const Icon(Icons.shield_outlined,color:Color(0xFF6A1B9A),size:20),const SizedBox(width:6),Text(t('تسلسل الصلاحيات','Hierarchie des roles','Permission levels'),style:const TextStyle(fontWeight:FontWeight.bold))]),
          const SizedBox(height:6),
          Text('• ${t('مشرف عام: كل شيء + إدارة الفريق والإعدادات','Super Admin: tout + equipe et reglages','Super Admin: everything + team and settings')}\n• ${t('مدير: المنتجات والمخزون + الطلبات والزبناء والمحاسبة','Gerant: produits et stock + commandes, clients, compta','Manager: products and stock + orders, customers, accounting')}\n• ${t('مسيّر: الطلبات والزبناء والمحاسبة فقط','Gestionnaire: commandes, clients, compta','Operator: orders, customers, accounting only')}\n• ${t('عميل: التسوق فقط (كل من يسجّل يبدأ هنا)','Client: achats uniquement (par defaut)','Customer: shopping only (everyone starts here)')}',style:const TextStyle(fontSize:12.5,height:1.5)),
        ])),
        Padding(padding:const EdgeInsets.fromLTRB(12,4,12,0),child:TextField(onChanged:(v)=>setState(()=>q=v),decoration:InputDecoration(hintText:t('بحث بالاسم أو البريد أو الهاتف','Rechercher...','Search by name, email or phone'),prefixIcon:const Icon(Icons.search),filled:true,fillColor:Colors.white,contentPadding:const EdgeInsets.symmetric(vertical:10),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)))),
        SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8,vertical:6),child:Row(children:[
          _chip('all',t('الكل','Tous','All')),_chip('staff',t('الفريق','Equipe','Staff')),_chip('customer',t('العملاء','Clients','Customers')),_chip('suspended',t('الموقوفون','Suspendus','Suspended')),
        ])),
        Expanded(child:loading?const Center(child:CircularProgressIndicator()):(error!=null?Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.cloud_off,size:48,color:Colors.grey),const SizedBox(height:8),Text(error!,textAlign:TextAlign.center),const SizedBox(height:10),ElevatedButton.icon(onPressed:_load,icon:const Icon(Icons.refresh),label:Text(t('إعادة المحاولة','Reessayer','Retry')))]))):(list.isEmpty?Center(child:Text(t('لا توجد حسابات','Aucun compte','No accounts'))):RefreshIndicator(onRefresh:_load,child:ListView.builder(padding:const EdgeInsets.fromLTRB(12,4,12,16),itemCount:list.length,itemBuilder:(c,i)=>_userTile(list[i])))))),
      ]),
    ));
  }
}

// ============================================================
// سجل العمليات (للمشرف العام فقط)
// ============================================================
class AuditPage extends StatefulWidget {
  final String Function(String,String,[String?]) tr;
  final String Function(Object) errText;
  final int lang;
  final Color mainColor;
  const AuditPage({super.key,required this.tr,required this.errText,required this.lang,required this.mainColor});
  @override State<AuditPage> createState()=>_AuditPageState();
}

class _AuditPageState extends State<AuditPage> {
  List<Map<String,dynamic>> rows=[]; bool loading=true; String? error;
  String t(String ar,String fr,[String? en])=>widget.tr(ar,fr,en);
  String _act(String a)=>{'insert':t('إضافة','Ajout','Added'),'update':t('تعديل','Modification','Updated'),'delete':t('حذف','Suppression','Deleted'),'role_change':t('تغيير صلاحية','Changement de role','Role changed'),'account_status':t('حالة الحساب','Statut du compte','Account status')}[a]??a;
  String _tbl(String s)=>{'products':t('المنتجات','Produits','Products'),'transactions':t('المعاملات المالية','Transactions','Transactions'),'orders':t('الطلبات','Commandes','Orders'),'customers':t('الزبناء','Clients','Customers'),'profiles':t('الحسابات','Comptes','Accounts')}[s]??s;
  IconData _ic(String a)=>{'insert':Icons.add_circle_outline,'update':Icons.edit_outlined,'delete':Icons.delete_outline,'role_change':Icons.admin_panel_settings_outlined,'account_status':Icons.block}[a]??Icons.history;
  Color _col(String a)=>{'insert':const Color(0xFF2E7D32),'update':const Color(0xFFEF6C00),'delete':const Color(0xFFE53935),'role_change':const Color(0xFF6A1B9A),'account_status':const Color(0xFF455A64)}[a]??Colors.grey;

  @override void initState(){ super.initState(); _load(); }

  Future<void> _load() async {
    setState((){ loading=true; error=null; });
    try{
      final r=await sb.from('audit_log').select().order('created_at',ascending:false).limit(150);
      rows=(r as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
    }catch(e){ error=widget.errText(e); }
    if(mounted) setState(()=>loading=false);
  }

  String _when(String? s){
    final d=DateTime.tryParse(s??'')?.toLocal(); if(d==null) return '';
    String two(int n)=>n.toString().padLeft(2,'0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override Widget build(BuildContext context){
    return Directionality(textDirection:widget.lang==0?TextDirection.rtl:TextDirection.ltr,child:Scaffold(
      backgroundColor:const Color(0xFFF4F7F6),
      appBar:AppBar(title:Text(t('سجل العمليات','Journal d activite','Activity log')),actions:[IconButton(icon:const Icon(Icons.refresh),tooltip:t('تحديث','Actualiser','Refresh'),onPressed:_load)]),
      body:loading?const Center(child:CircularProgressIndicator()):(error!=null?Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.cloud_off,size:48,color:Colors.grey),const SizedBox(height:8),Text(error!,textAlign:TextAlign.center),const SizedBox(height:10),ElevatedButton.icon(onPressed:_load,icon:const Icon(Icons.refresh),label:Text(t('إعادة المحاولة','Reessayer','Retry')))]))):(rows.isEmpty?Center(child:Text(t('لا توجد عمليات مسجّلة بعد','Aucune activite','No activity yet'))):RefreshIndicator(onRefresh:_load,child:ListView.builder(padding:const EdgeInsets.all(12),itemCount:rows.length,itemBuilder:(c,i){
        final r=rows[i]; final a=(r['action']??'') as String; final d=r['details'];
        final det=d is Map?d.entries.map((e)=>'${e.key}: ${e.value}').join(' • '):'';
        final who=((r['actor_name']??'') as String);
        return Card(margin:const EdgeInsets.only(bottom:8),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),child:ListTile(
          leading:CircleAvatar(backgroundColor:_col(a).withOpacity(0.12),child:Icon(_ic(a),color:_col(a))),
          title:Text('${_act(a)} • ${_tbl((r['table_name']??'') as String)}',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:14.5)),
          subtitle:Text('${det.isEmpty?'':'$det\n'}${who.isEmpty?t('النظام','Systeme','System'):who} • ${_when(r['created_at'] as String?)}',style:const TextStyle(fontSize:12.5)),
          isThreeLine:det.isNotEmpty,
        ));
      })))),
    ));
  }
}
