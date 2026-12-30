import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, SupabaseClient, AuthException, PostgrestException, FileOptions, OtpType, UserAttributes;
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';


// ===== الاتصال بقاعدة البيانات (Supabase) =====
const kSupabaseUrl = 'https://xchvkulmftsqwkbxhdgu.supabase.co';
const kAppVersion='1.0.0';
const kOwnerWhatsApp='212673774826'; // واتساب الاشتراكات
const kSupabaseKey = 'sb_publishable_H_iO0U3kp-raulfQCq6JKw_C08zjKOw';

// المتجر الحالي (فارغ = المتجر الافتراضي في قاعدة البيانات: aladdy)
String? activeStoreId;

SupabaseClient get sb => Supabase.instance.client;

// دالة لتغيير المتجر الحالي وحقن ترويسة x-store-id في كل طلبات Supabase
void applyStoreHeader(String? storeId) {
  StoreService().setActiveStore(storeId);
  activeStoreId = StoreService.activeStoreId;
}


// ===== خدمة المتاجر (مدمجة في هذا الملف) =====
class StoreService {
  static String? activeStoreId;
  void setActiveStore(String? storeId) {
    activeStoreId = (storeId == null || storeId.isEmpty) ? null : storeId;
    try {
      if (activeStoreId == null) { sb.rest.headers.remove('x-store-id'); }
      else { sb.rest.headers['x-store-id'] = activeStoreId!; }
    } catch (_) {}
    SharedPreferences.getInstance().then((p) {
      if (activeStoreId == null) { p.remove('active_store_id'); }
      else { p.setString('active_store_id', activeStoreId!); }
    });
  }
  Future<List<Map<String,dynamic>>> myStores() async {
    final uid = sb.auth.currentUser?.id;
    if (uid == null) return [];
    final rows = await sb.from('store_members').select('role, stores(*)').eq('user_id', uid);
    final out = <Map<String,dynamic>>[];
    for (final r in (rows as List)) {
      final m = Map<String,dynamic>.from(r as Map);
      final s = m['stores'] is Map ? Map<String,dynamic>.from(m['stores']) : <String,dynamic>{};
      out.add({...s, 'role': m['role']});
    }
    return out;
  }
  Future<void> createStore(String slug, String name) async {
    final uid = sb.auth.currentUser?.id;
    final s = await sb.from('stores').insert({'slug': slug, 'name': name.isEmpty ? slug : name}).select().single();
    await sb.from('store_members').insert({'store_id': s['id'], 'user_id': uid, 'role': 'admin'});
    applyStoreHeader(s['id']?.toString());
  }
}

class StoreSwitcherSheet extends StatefulWidget {
  final Future<void> Function() onStoreChanged;
  const StoreSwitcherSheet({super.key, required this.onStoreChanged});
  @override State<StoreSwitcherSheet> createState() => _StoreSwitcherSheetState();
}
class _StoreSwitcherSheetState extends State<StoreSwitcherSheet> {
  final _svc = StoreService();
  List<Map<String,dynamic>> stores = [];
  String? error; bool loading = true;
  static const _green = Color(0xFF00A676);
  static const _orange = Color(0xFFFF8A00);
  @override void initState() { super.initState(); _loadStores(); }
  Future<void> _loadStores() async {
    try { stores = await _svc.myStores(); }
    catch (e) { error = e.toString(); }
    if (mounted) setState(() => loading = false);
  }
  String _roleAr(String r) => {'owner':'مالك المنصة','admin':'مشرف عام','manager':'مدير','accountant':'مسيّر','customer':'عميل'}[r] ?? r;
  String _slugify(String v) => v.toLowerCase().trim().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

  Future<void> _create() async {
    final nameC = TextEditingController();
    final slugC = TextEditingController();
    bool slugTouched = false; bool busy = false; String? err;
    await showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
            child: Container(
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(3)))),
                const SizedBox(height: 18),
                Row(children: [
                  Container(width: 46, height: 46, decoration: BoxDecoration(color: _green.withOpacity(0.12), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.storefront_outlined, color: _green)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('إنشاء متجر جديد', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
                    Text('ستكون مشرفاً عاماً على هذا المتجر', style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
                  ])),
                  IconButton(icon: const Icon(Icons.close, color: Colors.grey), onPressed: busy ? null : () => Navigator.pop(c)),
                ]),
                const SizedBox(height: 18),
                TextField(
                  controller: nameC,
                  onChanged: (v) { if (!slugTouched) slugC.text = _slugify(v); setS(() => err = null); },
                  decoration: _dec('اسم المتجر', 'مثال: مكتبة العدي أو Ali PC', Icons.store_outlined),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: slugC, textDirection: TextDirection.ltr,
                  onChanged: (v) { slugTouched = true; setS(() => err = null); },
                  decoration: _dec('اسم الرابط slug', 'ali-pc', Icons.link_outlined),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: const Color(0xFFF7F9F8), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
                  child: Row(children: [
                    Icon(Icons.language_outlined, size: 18, color: Colors.grey.shade500),
                    const SizedBox(width: 8),
                    Expanded(child: Text('sellora.app/${slugC.text.trim().isEmpty ? '...' : slugC.text.trim()}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF37474F)))),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('حروف إنجليزية صغيرة وأرقام وشرطة فقط، ولا يمكن تكراره لمتجر آخر.', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ),
                if (err != null) Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFE53935).withOpacity(0.08), borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [const Icon(Icons.error_outline, color: Color(0xFFE53935), size: 19), const SizedBox(width: 8), Expanded(child: Text(err!, style: const TextStyle(color: Color(0xFFE53935), fontSize: 13)))]),
                  ),
                ),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: SizedBox(height: 54, child: OutlinedButton(
                    onPressed: busy ? null : () => Navigator.pop(c),
                    style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), side: BorderSide(color: Colors.grey.shade300)),
                    child: const Text('إلغاء', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Color(0xFF37474F))),
                  ))),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: SizedBox(height: 54, child: ElevatedButton.icon(
                    onPressed: busy ? null : () async {
                      final slug = slugC.text.trim();
                      if (nameC.text.trim().isEmpty) { setS(() => err = 'أدخل اسم المتجر أولاً.'); return; }
                      if (!RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$').hasMatch(slug)) { setS(() => err = 'اسم الرابط غير صحيح: حروف إنجليزية صغيرة وأرقام وشرطة بين الكلمات، مثال ali-pc'); return; }
                      setS(() { busy = true; err = null; });
                      try {
                        await _svc.createStore(slug, nameC.text.trim());
                        await widget.onStoreChanged();
                        if (c.mounted) Navigator.pop(c);
                        if (mounted) Navigator.pop(context);
                      } catch (e) {
                        final m = e.toString();
                        setS(() { busy = false; err = (m.contains('duplicate') || m.contains('23505') || m.contains('unique')) ? 'هذا اسم الرابط مستعمل لمتجر آخر، جرّب اسماً آخر.' : m; });
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    icon: busy ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)) : const Icon(Icons.add_business_outlined, size: 20),
                    label: Text(busy ? 'جارٍ الإنشاء...' : 'إنشاء المتجر', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ))),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _dec(String label, String hint, IconData icon) => InputDecoration(
    labelText: label, hintText: hint, prefixIcon: Icon(icon),
    filled: true, fillColor: const Color(0xFFF7F9F8),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
    focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16)), borderSide: BorderSide(color: _green, width: 1.6)),
  );

  @override Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(3)))),
          const SizedBox(height: 16),
          Row(children: [
            Container(width: 46, height: 46, decoration: BoxDecoration(color: _orange.withOpacity(0.13), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.swap_horiz_outlined, color: _orange)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('اختر المتجر', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
              Text('${stores.length} متجر مرتبط بحسابك', style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
            ])),
            IconButton(icon: const Icon(Icons.close, color: Colors.grey), onPressed: () => Navigator.pop(context)),
          ]),
          const SizedBox(height: 16),
          if (loading) const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: CircularProgressIndicator()))
          else if (error != null) Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFE53935).withOpacity(0.08), borderRadius: BorderRadius.circular(16)),
            child: Text(error!, style: const TextStyle(color: Color(0xFFE53935))),
          )
          else if (stores.isEmpty) Padding(
            padding: const EdgeInsets.symmetric(vertical: 22),
            child: Column(children: [
              Icon(Icons.storefront_outlined, size: 52, color: Colors.grey.shade400),
              const SizedBox(height: 10),
              Text('لا توجد متاجر مرتبطة بحسابك بعد', style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
            ]),
          )
          else Flexible(child: SingleChildScrollView(child: Column(children: stores.map((s) {
            final active = activeStoreId == s['id']?.toString();
            final name = (s['name'] ?? s['slug'] ?? '').toString();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  applyStoreHeader(s['id']?.toString());
                  await widget.onStoreChanged();
                  if (mounted) Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: active ? _green.withOpacity(0.07) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: active ? _green : Colors.grey.shade200, width: active ? 1.8 : 1),
                  ),
                  child: Row(children: [
                    Container(width: 48, height: 48, decoration: BoxDecoration(color: (active ? _green : _orange).withOpacity(0.13), borderRadius: BorderRadius.circular(15)), child: Icon(Icons.storefront_outlined, color: active ? _green : _orange)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
                      const SizedBox(height: 3),
                      Wrap(spacing: 6, children: [
                        Text('sellora.app/${s['slug'] ?? ''}', textDirection: TextDirection.ltr, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: _orange.withOpacity(0.13), borderRadius: BorderRadius.circular(20)), child: Text(_roleAr((s['role'] ?? '').toString()), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFEF6C00)))),
                      ]),
                    ])),
                    Icon(active ? Icons.check_circle : Icons.circle_outlined, color: active ? _green : Colors.grey.shade300),
                  ]),
                ),
              ),
            );
          }).toList()))),
          const SizedBox(height: 8),
          SizedBox(height: 54, child: ElevatedButton.icon(
            onPressed: _create,
            style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            icon: const Icon(Icons.add_business_outlined, size: 20),
            label: const Text('إنشاء متجر جديد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          )),
        ]),
      )),
    );
  }
}

// ============================================================
// SellOra - تطبيق أندرويد كامل
// المتجر + لوحة المدير + التسيير + المشرف العام
// يعمل بدون إنترنت - البيانات محفوظة في الهاتف
// عدّل أي شيء من داخل التطبيق عبر "المشرف العام"
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseKey);
  runApp(const SellOraApp());
}

class Settings {
  String storeAr = 'SellOra';
  String storeFr = 'SellOra';
  String storeEn = 'SellOra';
  double fontSize = 16;
  Color bgColor = const Color(0xFFF4FBF8);
  Color textColor = const Color(0xFF263238);
  String logoEmoji = '🛍️'; String logoPhoto=''; String coverPhoto='';
  String gmail = '';
  String whatsapp = '212600000000';
  String phone = '';
  String address = 'الرشيدية، المغرب';
  String hours = '9:00 - 21:00';
  Color mainColor = const Color(0xFF00A676);
  Color accentColor = const Color(0xFFFF8A00);
  String currency = 'د.م.';
  String reminderAr = 'السلام عليكم، نذكركم بأن لديكم دين مستحق لدينا.';
  String reminderEn = 'Hello, we remind you of your debt with us.';
  String reminderFr = 'Bonjour, nous vous rappelons votre dette chez nous.';
  List<String> categories=['كتب','إلكترونيات','أدوات مدرسية','لوازم مكتب'];
  String facebook='',tiktok='',instagram='',youtube='',telegram='',website='';
  Map<String,String> catIcons = {'كتب':'📚','إلكترونيات':'📱','أدوات مدرسية':'🎒','لوازم مكتب':'🗂️'};
  Map<String,dynamic> toJson()=>{'storeAr':storeAr,'storeFr':storeFr,'logoEmoji':logoEmoji,'logoPhoto':logoPhoto,'coverPhoto':coverPhoto,'gmail':gmail,'whatsapp':whatsapp,'phone':phone,'address':address,'hours':hours,'currency':currency,'reminderAr':reminderAr,'reminderFr':reminderFr,'catIcons':catIcons,'storeEn':storeEn,'reminderEn':reminderEn,'fontSize':fontSize,'mainColor':mainColor.value,'accentColor':accentColor.value,'bgColor':bgColor.value,'textColor':textColor.value,'categories':categories,'facebook':facebook,'tiktok':tiktok,'instagram':instagram,'youtube':youtube,'telegram':telegram,'website':website};
  static Settings fromJson(Map<String,dynamic> j){ var s=Settings(); if(j['storeAr']=='مكتبة العدي')j['storeAr']='SellOra'; if(j['storeFr']=='Librairie Aladdy')j['storeFr']='SellOra'; if(j['storeEn']=='Aladdy Library')j['storeEn']='SellOra'; if(j['logoEmoji']=='📚')j['logoEmoji']='🛍️'; s.storeAr=j['storeAr']??s.storeAr; s.storeFr=j['storeFr']??s.storeFr; s.logoEmoji=j['logoEmoji']??s.logoEmoji; s.logoPhoto=j['logoPhoto']??''; s.coverPhoto=j['coverPhoto']??''; s.gmail=j['gmail']??''; s.whatsapp=j['whatsapp']??s.whatsapp; s.phone=j['phone']??''; s.address=j['address']??s.address; s.hours=j['hours']??s.hours; s.currency=j['currency']??'د.م.'; s.reminderAr=j['reminderAr']??s.reminderAr; s.reminderFr=j['reminderFr']??s.reminderFr; s.storeEn=j['storeEn']??s.storeEn; s.reminderEn=j['reminderEn']??s.reminderEn; s.fontSize=(j['fontSize'] as num?)?.toDouble()??16; if(j['mainColor']!=null)s.mainColor=Color(j['mainColor']); if(j['accentColor']!=null)s.accentColor=Color(j['accentColor']); if(j['bgColor']!=null)s.bgColor=Color(j['bgColor']); if(j['textColor']!=null)s.textColor=Color(j['textColor']); if(j['categories']!=null)s.categories=List<String>.from(j['categories']); s.facebook=j['facebook']??''; s.tiktok=j['tiktok']??''; s.instagram=j['instagram']??''; s.youtube=j['youtube']??''; s.telegram=j['telegram']??''; s.website=j['website']??''; if(j['catIcons']!=null) s.catIcons=Map<String,String>.from(j['catIcons']); return s; }
}

class Product {
  String id, nameAr, nameFr, nameEn, cat, descAr, descFr, descEn, icon;
  String? imageUrl; double? oldPrice; int sold=0; String? createdAt;
  bool get isNew { final d=DateTime.tryParse(createdAt??''); return d!=null&&DateTime.now().difference(d).inDays<=7; }
  int get discountPct=>(oldPrice!=null&&oldPrice!>price)?(((oldPrice!-price)/oldPrice!)*100).round():0;
  double price; int stock; bool available;
  Product({required this.id, required this.nameAr, required this.nameFr, required this.cat, required this.price, this.stock=20, this.available=true, this.nameEn='', this.descAr='', this.descFr='', this.descEn='', this.icon='📦', this.imageUrl, this.oldPrice, this.sold=0, this.createdAt});
  Map<String,dynamic> toJson()=>{'id':id,'nameAr':nameAr,'nameFr':nameFr,'cat':cat,'price':price,'stock':stock,'available':available,'descAr':descAr,'descFr':descFr,'nameEn':nameEn,'descEn':descEn,'icon':icon,'imageUrl':imageUrl,'oldPrice':oldPrice,'sold':sold,'createdAt':createdAt};
  static Product fromJson(Map<String,dynamic> j)=>Product(id:j['id'],nameAr:j['nameAr'],nameFr:j['nameFr'],cat:j['cat'],price:(j['price'] as num).toDouble(),stock:j['stock']??20,available:j['available']??true,descAr:j['descAr']??'',descFr:j['descFr']??'',nameEn:j['nameEn']??'',descEn:j['descEn']??'',icon:j['icon']??'📦',imageUrl:j['imageUrl'],oldPrice:(j['oldPrice'] as num?)?.toDouble(),sold:(j['sold'] as num?)?.toInt()??0,createdAt:j['createdAt']);
  static Product fromDb(Map<String,dynamic> j)=>Product(id:j['id'].toString(),nameAr:j['name_ar']??'',nameFr:j['name_fr']??'',nameEn:j['name_en']??'',cat:j['cat']??'',price:(j['price'] as num).toDouble(),stock:(j['stock'] as num?)?.toInt()??0,available:j['available']??true,descAr:j['desc_ar']??'',descFr:j['desc_fr']??'',descEn:j['desc_en']??'',icon:j['icon']??'📦',imageUrl:j['image_url'],oldPrice:(j['old_price'] as num?)?.toDouble(),sold:(j['sold'] as num?)?.toInt()??0,createdAt:j['created_at']?.toString());
}
class Customer { String id,name,phone,address,photo; double debt; Customer({required this.id,required this.name,required this.phone,this.address='',this.debt=0,this.photo=''}); Map<String,dynamic> toJson()=>{'id':id,'name':name,'phone':phone,'address':address,'debt':debt,'photo':photo}; static Customer fromJson(Map<String,dynamic> j)=>Customer(id:j['id'],name:j['name'],phone:j['phone'],address:j['address']??'',debt:(j['debt'] as num?)?.toDouble()??0);  static Customer fromDb(Map<String,dynamic> j)=>Customer(id:j['id'].toString(),name:j['name']??'',phone:j['phone']??'',address:j['address']??'',debt:(j['debt'] as num?)?.toDouble()??0); }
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

class SellOraApp extends StatefulWidget { const SellOraApp({super.key}); @override State<SellOraApp> createState()=>_SellOraAppState(); }
class _SellOraAppState extends State<SellOraApp> {
  int lang=0; bool get isFr=>lang==1;
  Settings settings=Settings();
  List<Product> products=[];
  List<Customer> customers=[];
  List<Tx> txs=[];
  Map<String,int> cart={}; Set<String> fav={}; int tab=0; String search=''; String filterCat='الكل';
  List<Map<String,dynamic>> orders=[];
  String role='guest', userName='', userPhoto=''; Timer? _settingsTimer; Future<void> _dbChain=Future.value();
  Map<String, dynamic>? storeInfo;
  final navKey=GlobalKey<NavigatorState>(); final msgKey=GlobalKey<ScaffoldMessengerState>();
  BuildContext get ctx=>navKey.currentContext!;
  bool get loggedIn=>sb.auth.currentUser!=null;
  bool get isOwner=>role=='owner';
  bool get isStaff=>role=='accountant'||role=='manager'||role=='admin'||isOwner;
  bool get isManager=>role=='manager'||role=='admin'||isOwner;
  bool get isAdmin=>role=='admin'||isOwner;
  void _enqueue(Future<void> Function() f){ _dbChain=_dbChain.then((_)=>f()).catchError((_){}); }

  @override void initState(){ super.initState(); _load(); _poll=Timer.periodic(const Duration(seconds:45),(_)=>_pollOrders()); _bannerTimer=Timer.periodic(const Duration(seconds:4),(_){ if(tab==0&&_bannerCtl.hasClients){ _bannerCtl.animateToPage((_bannerIdx+1)%3,duration:const Duration(milliseconds:450),curve:Curves.easeInOut); } }); }
  @override void dispose(){ _poll?.cancel(); _bannerTimer?.cancel(); _bannerCtl.dispose(); searchCtl.dispose(); adminSearchCtl.dispose(); customerCtl.dispose(); _settingsTimer?.cancel(); super.dispose(); }
  Future<void> _load() async {
    final p=await SharedPreferences.getInstance(); lang=p.getInt('lang')??0; fav=(p.getStringList('fav')??[]).toSet();
    final savedStore = p.getString('active_store_id');
    if(savedStore != null && savedStore.isNotEmpty) applyStoreHeader(savedStore);
    if(loggedIn) role=p.getString('c_role')??'customer';
    try{ if(p.getString('c_settings')!=null) settings=Settings.fromJson(jsonDecode(p.getString('c_settings')!)); if(p.getString('c_products')!=null) products=(jsonDecode(p.getString('c_products')!) as List).map((e)=>Product.fromJson(e)).toList(); }catch(_){}
    setState((){});
    await _refresh();
  }
  Future<void> _loadRole() async {
    final u=sb.auth.currentUser;
    if(u==null){ role='guest'; userName=''; }
    else {
      Map<String,dynamic>? r;
      try{ r=await sb.from('profiles').select('role,full_name,active').eq('id',u.id).maybeSingle(); }
      catch(_){ r=await sb.from('profiles').select('role,full_name').eq('id',u.id).maybeSingle(); }
      if(r!=null && r['active']==false){
        await sb.auth.signOut(); role='guest'; userName='';
        toast(tr('حسابك موقوف. تواصل مع الإدارة','Compte suspendu. Contactez l administration','Your account is suspended. Contact the administrators'));
      } else { role=(r?['role'] as String?)??'customer'; userName=(r?['full_name'] as String?)??''; }
    }
    final p=await SharedPreferences.getInstance(); await p.setString('c_role',role); userPhoto=u==null?'':(p.getString('user_photo_'+u.id)??''); if(u!=null&&userPhoto.isEmpty){ try{ final pr=await sb.from('profiles').select('avatar_photo').eq('id',u.id).maybeSingle(); final ap=(pr?['avatar_photo']??'').toString(); if(ap.isNotEmpty){ userPhoto=ap; await p.setString('user_photo_'+u.id,ap); } }catch(_){} }
  }
  Future<void> _refresh() async {
    String? firstErr;
    Future<void> step(Future<void> Function() f) async { try{ await f(); }catch(e){ firstErr??=_errMsg(e); } }
    await step(_loadRole);
    await step(() async {
      final info = await sb.rpc('my_store_info');
      if (info is Map) storeInfo = Map<String, dynamic>.from(info);
    });
    await step(() async {
      final s=await sb.from('app_settings').select('data').eq('id',1).maybeSingle();
      if(s!=null && s['data'] is Map && (s['data'] as Map).isNotEmpty) settings=Settings.fromJson(Map<String,dynamic>.from(s['data'] as Map));
    });
    await step(() async {
      final pr=await sb.from('products').select().order('created_at');
      products=(pr as List).map((e)=>Product.fromDb(Map<String,dynamic>.from(e as Map))).toList();
    });
    if(isStaff){
      await step(() async { final cu=await sb.from('customers').select().order('created_at'); customers=(cu as List).map((e)=>Customer.fromDb(Map<String,dynamic>.from(e as Map))).toList(); final _pp=await SharedPreferences.getInstance(); for(final c in customers){ c.photo=_pp.getString('cust_photo_'+c.id)??''; } });
      await step(() async { final tx=await sb.from('transactions').select().order('created_at',ascending:false).limit(300); txs=(tx as List).map((e)=>Tx.fromDb(Map<String,dynamic>.from(e as Map))).toList(); });
      await step(() async { final od=await sb.from('orders').select('*, order_items(name,qty,price)').order('created_at',ascending:false).limit(200); orders=(od as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList(); });
    } else { customers=[]; txs=[]; orders=[]; }
    if(loggedIn&&!isStaff){ await step(() async { final r=await sb.from('orders').select('id,status').eq('user_id',sb.auth.currentUser!.id); _myActive=(r as List).where((e)=>['new','preparing','shipped'].contains((e as Map)['status'])).length; }); } else { _myActive=0; }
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
        pay='debt'; custId=chosen!.id; note='${tr('الاسم','Nom','Name')}: ${chosen!.name} | ${tr('الهاتف','Tel','Phone')}: ${chosen!.phone} | ${tr('العنوان','Adresse','Address')}: ${chosen!.address}';
      } else { pay='cash'; }
    } else {
      var nm=userName,ph='',addr=''; var ok=false;
      await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('بيانات التوصيل','Livraison','Delivery details')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextFormField(initialValue:nm,decoration:InputDecoration(labelText:tr('اسم المشتري','Nom de l acheteur','Buyer name')),onChanged:(v)=>nm=v),const SizedBox(height:8),TextField(decoration:InputDecoration(labelText:tr('الهاتف','Telephone','Phone')),keyboardType:TextInputType.phone,onChanged:(v)=>ph=v),const SizedBox(height:8),TextField(decoration:InputDecoration(labelText:tr('العنوان','Adresse','Address')),onChanged:(v)=>addr=v)]),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إلغاء','Annuler','Cancel'))),ElevatedButton(onPressed:(){ if(nm.trim().isEmpty||ph.trim().isEmpty||addr.trim().isEmpty) return; ok=true; Navigator.pop(c);},child:Text(tr('تأكيد الطلب','Confirmer','Confirm order')))]));
      if(!ok) return;
      note='${tr('الاسم','Nom','Name')}: ${nm.trim()} | ${tr('الهاتف','Tel','Phone')}: ${ph.trim()} | ${tr('العنوان','Adresse','Address')}: ${addr.trim()}';
    }
    try{
      final items=cart.entries.map((e)=>{'product_id':e.key,'qty':e.value}).toList();
      await sb.rpc('place_order',params:{'p_items':items,'p_payment':pay,'p_customer':custId,'p_note':note});
      cart.clear(); await _refresh();
      toast(tr('تم إتمام الطلب بنجاح','Commande terminee','Order completed successfully'));
    }catch(e){ _err(e); }
  }

  Future<void> openWhats(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${tr('المبلغ:','Montant:','Amount:')} ${c.debt} ${cur}'); final uri=Uri.parse('https://wa.me/${c.phone}?text=$msg'); try{ final ok=await launchUrl(uri,mode:LaunchMode.externalApplication); if(!ok) toast(tr('تعذر فتح الرابط','Lien impossible a ouvrir','Could not open the link')); }catch(_){ toast(tr('تعذر فتح الرابط','Lien impossible a ouvrir','Could not open the link')); } }
  Future<void> openSms(Customer c) async { final msg=Uri.encodeComponent('${lang==0?settings.reminderAr:(lang==1?settings.reminderFr:settings.reminderEn)} ${c.debt} ${cur}'); final uri=Uri.parse('sms:${c.phone}?body=$msg'); try{ await launchUrl(uri,mode:LaunchMode.externalApplication); }catch(_){} }
  Future<void> backupGmail() async { final summary='${tr('SellOra - نسخة احتياطية','SellOra - Sauvegarde','SellOra - Backup')}\n${tr('المنتجات','Produits','Products')}: ${products.length}\n${tr('الزبناء','Clients','Customers')}: ${customers.length}\n${tr('الديون','Dettes','Debts')}: $totalDebt\n${tr('المداخيل','Revenus','Income')}: $income\n${tr('المصاريف','Depenses','Expenses')}: $expense\n${tr('المنتجات','Produits','Products')}: ${products.map((e)=>'${pName(e)} - ${e.price}').join(', ')}\n${tr('الزبناء','Clients','Customers')}: ${customers.map((e)=>'${e.name} - ${e.debt}').join(', ')}'; final uri=Uri.parse('https://mail.google.com/mail/?view=cm&fs=1&to=${settings.gmail}&su=${Uri.encodeComponent(tr('نسخة احتياطية - SellOra','Sauvegarde - SellOra','Backup - SellOra'))}&body=${Uri.encodeComponent(summary)}'); if(settings.gmail.trim().isEmpty){ toast(tr('أدخل Gmail في المشرف العام أولا','Entrez Gmail dans Admin','Enter Gmail in Super Admin first')); return; } try{ await launchUrl(uri,mode:LaunchMode.externalApplication); }catch(_){} }

  @override Widget build(BuildContext context){
    if(!(tab==0||tab==4||tab==5||tab==6||(tab==1&&isStaff))) tab=0;
    final navs=<_Nav>[
      _Nav([0],BottomNavigationBarItem(icon:const Icon(Icons.storefront_outlined),activeIcon:const Icon(Icons.storefront),label:tr('الرئيسية','Accueil','Home'))),
      _Nav([4],BottomNavigationBarItem(icon:const Icon(Icons.grid_view_outlined),activeIcon:const Icon(Icons.grid_view_rounded),label:tr('الأصناف','Categories','Categories'))),
      _Nav([5],BottomNavigationBarItem(icon:Badge(isLabelVisible:cartCount>0,label:Text('$cartCount'),child:const Icon(Icons.shopping_cart_outlined)),activeIcon:Badge(isLabelVisible:cartCount>0,label:Text('$cartCount'),child:const Icon(Icons.shopping_cart)),label:tr('السلة','Panier','Cart'))),
      if(isStaff) _Nav([1],BottomNavigationBarItem(icon:const Icon(Icons.dashboard_customize_outlined),activeIcon:const Icon(Icons.dashboard_customize),label:tr('الإدارة','Gestion','Manage'))),
      _Nav([6],BottomNavigationBarItem(icon:const Icon(Icons.person_outline),activeIcon:const Icon(Icons.person),label:tr('حسابي','Compte','Account'))),
    ];
    final navIndex=navs.indexWhere((n)=>n.tabs.contains(tab));
    return Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr, child: MaterialApp(
      debugShowCheckedModeBanner:false, navigatorKey:navKey, scaffoldMessengerKey:msgKey,
      builder:(c,child)=>Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:child??const SizedBox.shrink()),
      title: lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn),
      theme: ThemeData(primaryColor:settings.mainColor,scaffoldBackgroundColor:settings.bgColor,colorScheme:ColorScheme.fromSeed(seedColor:settings.mainColor,brightness:Brightness.light),useMaterial3:true,textTheme:TextTheme(bodyMedium:TextStyle(fontSize:settings.fontSize,color:settings.textColor),bodyLarge:TextStyle(fontSize:settings.fontSize+2,color:settings.textColor),titleMedium:TextStyle(color:settings.textColor),titleLarge:TextStyle(color:settings.textColor),labelLarge:TextStyle(color:settings.textColor)),
        cardTheme:CardThemeData(color:Colors.white,elevation:2,shadowColor:Colors.black12,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18))),
        elevatedButtonTheme:ElevatedButtonThemeData(style:ElevatedButton.styleFrom(backgroundColor:settings.mainColor,foregroundColor:Colors.white,elevation:0,padding:const EdgeInsets.symmetric(horizontal:18,vertical:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),textStyle:const TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
        inputDecorationTheme:InputDecorationThemeData(filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)),
        chipTheme:ChipThemeData(backgroundColor:Colors.white,selectedColor:settings.accentColor,labelStyle:TextStyle(fontWeight:FontWeight.bold,color:settings.textColor),secondaryLabelStyle:const TextStyle(fontWeight:FontWeight.bold,color:Colors.white),checkmarkColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),side:BorderSide.none))),
      home: PopScope(canPop:tab==0,onPopInvoked:(didPop){ if(didPop) return; setState((){ if(tab==1&&adminSection!=0){ adminSection=0; } else { tab=0; } }); },child:Scaffold(
        appBar: AppBar(elevation:0,scrolledUnderElevation:0,backgroundColor:Colors.white,surfaceTintColor:Colors.transparent,foregroundColor:const Color(0xFF212121),centerTitle:true,titleSpacing:0,
          title:Row(mainAxisSize:MainAxisSize.min,children:[settings.logoPhoto.isEmpty?Text(settings.logoEmoji,style:const TextStyle(fontSize:28)):CircleAvatar(radius:19,backgroundImage:MemoryImage(base64Decode(settings.logoPhoto))),const SizedBox(width:8),Text(lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn),overflow:TextOverflow.ellipsis,style:TextStyle(fontWeight:FontWeight.w900,fontSize:24,color:settings.accentColor))]),
          actions:[
            if(isOwner) IconButton(icon:const Icon(Icons.swap_horiz,size:26),tooltip:tr('تبديل المتجر','Changer de boutique','Switch store'),onPressed:()=>showModalBottomSheet(context:navKey.currentContext!,isScrollControlled:true,builder:(_)=>StoreSwitcherSheet(onStoreChanged:_refresh))),
            IconButton(icon:Badge(isLabelVisible:bellCount>0,label:Text('$bellCount'),child:const Icon(Icons.notifications_none,size:28)),tooltip:tr('الإشعارات','Notifications','Notifications'),onPressed:_bellTap),
            const SizedBox(width:4),
          ]),
        body: _body(),
        bottomNavigationBar: BottomNavigationBar(currentIndex:navIndex<0?0:navIndex,onTap:(i)=>setState(()=>tab=navs[i].tabs.first),backgroundColor:Colors.white,elevation:10,selectedItemColor:settings.accentColor,unselectedItemColor:const Color(0xFF424242),selectedLabelStyle:const TextStyle(fontWeight:FontWeight.bold,fontSize:12.5),unselectedLabelStyle:const TextStyle(fontSize:12.5),showUnselectedLabels:true,type:BottomNavigationBarType.fixed,items:navs.map((n)=>n.item).toList()),
      )),
    )); 
  }

  // ===================== واجهة المتجر (أسلوب AliExpress) =====================
  final _bannerCtl=PageController(viewportFraction:0.92); Timer? _bannerTimer; int _bannerIdx=0;
  String? loadError; bool loading=true;
  String sortBy='default'; bool onlyInStock=false; String _catSel=''; int _myActive=0;
  final searchCtl=TextEditingController();
  int adminSection=0; String orderFilter='all'; String txPeriod='month'; String adminStock='all'; String adminCat='all';
  final adminSearchCtl=TextEditingController(); final customerCtl=TextEditingController();
  int get bellCount=>isStaff?orders.where((o)=>o['status']=='new').length:_myActive;
  int get cartCount=>cart.values.fold(0,(a,b)=>a+b);

  String _fmt(double v)=>v==v.roundToDouble()?v.toStringAsFixed(0):v.toStringAsFixed(2);

  Widget _badge(String s)=>Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:2),decoration:BoxDecoration(color:const Color(0xFFE53935),borderRadius:BorderRadius.circular(6)),child:Text(s,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:11.5)));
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

  Widget _searchBar(){
    final active=sortBy!='default'||onlyInStock;
    return Padding(padding:const EdgeInsets.fromLTRB(12,10,12,8),child:Container(
      height:52,
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(30),border:Border.all(color:const Color(0xFF212121),width:2)),
      child:Row(children:[
        IconButton(icon:Badge(isLabelVisible:active,child:const Icon(Icons.tune,color:Color(0xFF212121))),tooltip:tr('فرز وتصفية','Trier et filtrer','Sort and filter'),onPressed:_filterSheet),
        Expanded(child:TextField(controller:searchCtl,onChanged:(v)=>setState(()=>search=v),decoration:InputDecoration(hintText:tr('ابحث عن منتج...','Rechercher un produit...','Search for a product...'),border:InputBorder.none,enabledBorder:InputBorder.none,focusedBorder:InputBorder.none,filled:false,isDense:true,contentPadding:const EdgeInsets.symmetric(vertical:12)))),
        Container(margin:const EdgeInsets.all(4),width:42,height:42,decoration:const BoxDecoration(color:Color(0xFF212121),shape:BoxShape.circle),child:const Icon(Icons.search,color:Colors.white)),
      ])));
  }

  void _filterSheet(){
    final opts=<List<String>>[
      ['default',tr('الافتراضي','Par defaut','Default')],
      ['new',tr('الأحدث','Plus recents','Newest')],
      ['price_asc',tr('الأرخص','Prix croissant','Price: low to high')],
      ['price_desc',tr('الأغلى','Prix decroissant','Price: high to low')],
      ['sold',tr('الأكثر مبيعا','Meilleures ventes','Best selling')],
      ['discount',tr('أكبر خصم','Plus grosses remises','Biggest discount')],
    ];
    showModalBottomSheet(context:ctx,backgroundColor:Colors.white,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(22))),builder:(c)=>StatefulBuilder(builder:(c,setS)=>SafeArea(child:Padding(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(tr('فرز وتصفية','Trier et filtrer','Sort and filter'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:opts.map((o)=>ChoiceChip(label:Text(o[1]),selected:sortBy==o[0],onSelected:(_){ setState(()=>sortBy=o[0]); setS((){}); })).toList()),
      const SizedBox(height:6),
      SwitchListTile(contentPadding:EdgeInsets.zero,value:onlyInStock,onChanged:(v){ setState(()=>onlyInStock=v); setS((){}); },title:Text(tr('المتوفر فقط','En stock uniquement','In stock only'))),
      const SizedBox(height:6),
      Row(children:[
        Expanded(child:OutlinedButton(onPressed:(){ setState((){ sortBy='default'; onlyInStock=false; }); setS((){}); },child:Text(tr('إعادة ضبط','Reinitialiser','Reset')))),
        const SizedBox(width:10),
        Expanded(child:ElevatedButton(onPressed:()=>Navigator.pop(c),child:Text(tr('تم','OK','Done')))),
      ]),
    ])))));
  }

  String _fmtSold(int n)=>n>=1000?'${(n/1000).toStringAsFixed(n>=10000?0:1)}K':'$n';

  Widget _tagBadge(String s,Color c)=>Container(padding:const EdgeInsets.symmetric(horizontal:7,vertical:2),decoration:BoxDecoration(color:c,borderRadius:BorderRadius.circular(6)),child:Text(s,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:11)));

  Widget _promoCard(String title,String sub,Color subColor,Color bg,Product p,VoidCallback onHeader)=>Expanded(child:Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(18)),child:Column(children:[
    GestureDetector(onTap:onHeader,behavior:HitTestBehavior.opaque,child:Column(children:[
      Text(title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[Flexible(child:Text(sub,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:12.5,color:subColor,fontWeight:FontWeight.w600))),Icon(Icons.chevron_right,size:16,color:subColor)]),
    ])),
    const SizedBox(height:8),
    GestureDetector(onTap:()=>_productDetails(p),child:Column(children:[
      AspectRatio(aspectRatio:1,child:_prodImage(p,300,56,radius:14)),
      const SizedBox(height:6),
      Row(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[
        Text(_fmt(p.price),style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:Color(0xFFE53935))),
        Text(' $cur',style:const TextStyle(fontSize:11.5,color:Color(0xFFE53935))),
        if(p.oldPrice!=null&&p.oldPrice!>p.price) Padding(padding:const EdgeInsets.symmetric(horizontal:6),child:Text(_fmt(p.oldPrice!),style:const TextStyle(fontSize:12,color:Colors.grey,decoration:TextDecoration.lineThrough))),
      ]),
      Text(p.sold>0?'+${_fmtSold(p.sold)} ${tr('مبيع','vendus','sold')}':pName(p),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12.5,color:Colors.black54)),
    ])),
  ])));

  Widget _promoRow(){
    final avail=products.where((p)=>p.available).toList();
    if(avail.length<2) return const SizedBox.shrink();
    final bySold=[...avail]..sort((a,b)=>b.sold.compareTo(a.sold));
    final byDisc=[...avail]..sort((a,b)=>b.discountPct.compareTo(a.discountPct));
    final newest=avail.reversed.toList();
    final hasBest=bySold.first.sold>0; final hasDeal=byDisc.first.discountPct>0;
    final a=hasBest?bySold.first:newest.first;
    Product pickOther(List<Product> src)=>src.firstWhere((p)=>p.id!=a.id,orElse:()=>src.first);
    final b=hasDeal?pickOther(byDisc):pickOther(newest);
    return Padding(padding:const EdgeInsets.fromLTRB(12,4,12,8),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      _promoCard(hasBest?tr('الأكثر مبيعا','Meilleures ventes','Best sellers'):tr('وصل حديثا','Nouveautes','New arrivals'),tr('اكتشف المزيد','Voir plus','See more'),settings.accentColor,const Color(0xFFFFF4E0),a,()=>setState((){ filterCat='الكل'; sortBy=hasBest?'sold':'new'; })),
      const SizedBox(width:10),
      _promoCard(hasDeal?tr('عرض اليوم','Deal du jour','Deal of the day'):tr('وصل حديثا','Nouveautes','New arrivals'),hasDeal?tr('خصم يصل إلى ${byDisc.first.discountPct}%','Jusqu a -${byDisc.first.discountPct}%','Up to -${byDisc.first.discountPct}% off'):tr('اكتشف المزيد','Voir plus','See more'),const Color(0xFFE53935),const Color(0xFFF7F2F2),b,()=>setState((){ filterCat=hasDeal?'__deals__':'الكل'; if(!hasDeal) sortBy='new'; })),
    ]));
  }

  Widget _categoryTabs(){
    final cats=['الكل','__deals__',...settings.categories.where((c)=>isStaff||products.any((p)=>p.available&&p.cat==c))];
    return SizedBox(height:96,child:ListView.builder(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:6),itemCount:cats.length,itemBuilder:(c,i){
      final k=cats[i]; final sel=filterCat==k;
      final emoji=k=='الكل'?'❤️':(k=='__deals__'?'🔥':(settings.catIcons[k]??'🛍️'));
      final label=k=='الكل'?tr('لك','Pour vous','For you'):(k=='__deals__'?tr('تخفيضات','Promos','Deals'):catTr(k));
      return GestureDetector(onTap:()=>setState(()=>filterCat=k),behavior:HitTestBehavior.opaque,child:SizedBox(width:80,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Text(emoji,style:TextStyle(fontSize:sel?38:34)),
        const SizedBox(height:4),
        Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:13.5,fontWeight:sel?FontWeight.w800:FontWeight.w500,color:sel?const Color(0xFF212121):Colors.black54)),
        const SizedBox(height:4),
        AnimatedContainer(duration:const Duration(milliseconds:200),width:sel?24:0,height:3,decoration:BoxDecoration(color:const Color(0xFF212121),borderRadius:BorderRadius.circular(2))),
      ])));
    }));
  }

  Widget _banners(){
    final store=lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn);
    final items=<_Banner>[
      _Banner(const Color(0xFFFF8A00),const Color(0xFFFF3D00),'${settings.logoEmoji} $store',tr('منصة مغربية تجمع المتاجر والزبناء في مكان واحد','La plateforme marocaine qui réunit boutiques et clients','The Moroccan platform bringing stores and customers together'),tr('تسوّق الآن','Acheter','Shop now'),Icons.storefront,()=>setState(()=>filterCat='الكل')),
      _Banner(const Color(0xFF00B4DB),const Color(0xFF0083B0),tr('اشترِ من متاجر متعددة','Achetez dans plusieurs boutiques','Shop from many stores'),tr('منتجات متنوعة من بائعين مختلفين، والدفع عند الاستلام','Des produits de vendeurs différents, paiement à la livraison','Products from different sellers, cash on delivery'),tr('اكتشف المتاجر','Découvrir','Discover stores'),Icons.shopping_bag,()=>setState(()=>filterCat='الكل')),
      _Banner(const Color(0xFF00A676),const Color(0xFF00795A),tr('افتح متجرك الخاص','Ouvrez votre propre boutique','Open your own store'),tr('بِع منتجاتك وابدأ تجارتك على SellOra اليوم','Vendez vos produits et lancez votre commerce sur SellOra','Sell your products and start your business on SellOra today'),tr('أنشئ متجرك','Créer ma boutique','Create my store'),Icons.add_business,(){ if(loggedIn){ showModalBottomSheet(context:ctx,isScrollControlled:true,builder:(_)=>StoreSwitcherSheet(onStoreChanged:_refresh)); } else { _authDialog(); } }),
      _Banner(const Color(0xFF8E2DE2),const Color(0xFF4A00E0),tr('عروض وتخفيضات','Promotions','Deals and discounts'),tr('اكتشف أفضل العروض من كل المتاجر','Découvrez les meilleures offres de toutes les boutiques','Discover the best deals from all stores'),tr('اكتشف العروض','Voir les offres','See deals'),Icons.local_offer,()=>setState(()=>filterCat='__deals__')),
    ];
    return Column(children:[
      SizedBox(height:140,child:PageView.builder(controller:_bannerCtl,itemCount:items.length,onPageChanged:(i)=>setState(()=>_bannerIdx=i),itemBuilder:(c,i){
        final b=items[i];
        return GestureDetector(onTap:b.onTap,child:Container(margin:const EdgeInsets.symmetric(horizontal:5,vertical:6),padding:const EdgeInsets.all(18),decoration:BoxDecoration(gradient:LinearGradient(colors:[b.c1,b.c2],begin:Alignment.topRight,end:Alignment.bottomLeft),borderRadius:BorderRadius.circular(20),boxShadow:const [BoxShadow(color:Color(0x26000000),blurRadius:10,offset:Offset(0,4))]),
          child:Stack(children:[const Positioned.fill(child:_FloatShapes()),Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[
            Text(b.title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.bold)),
            const SizedBox(height:4),
            Text(b.sub,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Color(0xE6FFFFFF),fontSize:14)),
            const SizedBox(height:10),
            Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:5),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Text(b.btn,style:TextStyle(color:b.c2,fontWeight:FontWeight.bold,fontSize:13))),
          ])),
          TweenAnimationBuilder<double>(key:ValueKey('bannerIcon$i'),tween:Tween(begin:0.8,end:1),duration:const Duration(milliseconds:900),curve:Curves.easeOutBack,builder:(c,v,child)=>Transform.translate(offset:Offset(0,(1-v)*16),child:Transform.scale(scale:v,child:child)),child:SizedBox(width:104,height:104,child:Stack(alignment:Alignment.center,children:[
            Container(width:92,height:92,decoration:BoxDecoration(color:Colors.white,shape:BoxShape.circle,boxShadow:const [BoxShadow(color:Color(0x33000000),blurRadius:14,offset:Offset(0,6))]),child:Icon(b.icon,size:48,color:b.c2)),
            Positioned(top:0,right:2,child:Container(width:30,height:30,decoration:const BoxDecoration(color:Color(0xE6FFFFFF),shape:BoxShape.circle),child:Icon(Icons.star,size:17,color:b.c1))),
            Positioned(bottom:2,left:0,child:Container(width:30,height:30,decoration:const BoxDecoration(color:Color(0xE6FFFFFF),shape:BoxShape.circle),child:Icon(Icons.favorite,size:16,color:b.c1))),
          ]))),
          ])])));
      })),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:List.generate(items.length,(i)=>AnimatedContainer(duration:const Duration(milliseconds:250),margin:const EdgeInsets.symmetric(horizontal:3),width:_bannerIdx==i?18:6,height:6,decoration:BoxDecoration(color:_bannerIdx==i?settings.accentColor:Colors.grey.shade300,borderRadius:BorderRadius.circular(3))))),
    ]);
  }

  Widget _categoryRow(){
    final cats=['الكل','__deals__','__fav__',...settings.categories.where((c)=>isStaff||products.any((p)=>p.available&&p.cat==c))];
    return SizedBox(height:96,child:ListView.builder(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8),itemCount:cats.length,itemBuilder:(c,i){
      final k=cats[i]; final sel=filterCat==k;
      final emoji=k=='الكل'?'🏬':(k=='__deals__'?'🔥':(k=='__fav__'?'❤️':(settings.catIcons[k]??'🛍️')));
      final label=k=='__deals__'?tr('تخفيضات','Promos','Deals'):(k=='__fav__'?tr('المفضلة','Favoris','Favorites'):catTr(k));
      final col=k=='الكل'?settings.accentColor:(k=='__deals__'?const Color(0xFFE53935):(k=='__fav__'?const Color(0xFFE91E63):catColor(k)));
      return GestureDetector(onTap:()=>setState(()=>filterCat=k),child:Container(width:76,margin:const EdgeInsets.symmetric(horizontal:3),child:Column(children:[
        const SizedBox(height:8),
        AnimatedContainer(duration:const Duration(milliseconds:200),width:54,height:54,decoration:BoxDecoration(color:col.withOpacity(sel?0.25:0.12),shape:BoxShape.circle,border:Border.all(color:sel?col:Colors.transparent,width:2)),child:Center(child:Text(emoji,style:const TextStyle(fontSize:26)))),
        const SizedBox(height:4),
        Text(label,maxLines:1,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:TextStyle(fontSize:12,fontWeight:sel?FontWeight.bold:FontWeight.normal,color:sel?col:settings.textColor)),
      ])));
    }));
  }

  Widget _hSection(String title,List<Product> items,{VoidCallback? onMore})=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Padding(padding:const EdgeInsets.fromLTRB(14,14,14,6),child:Row(children:[
      Expanded(child:Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
      if(onMore!=null) GestureDetector(onTap:onMore,child:Text(tr('عرض الكل ›','Voir tout ›','See all ›'),style:TextStyle(color:settings.accentColor,fontWeight:FontWeight.bold))),
    ])),
    SizedBox(height:192,child:ListView.builder(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),itemCount:items.length,itemBuilder:(c,i)=>_miniCard(items[i]))),
  ]);

  Widget _miniCard(Product p)=>GestureDetector(onTap:()=>_productDetails(p),child:Container(width:130,margin:const EdgeInsets.symmetric(horizontal:4),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Stack(children:[_prodImage(p,122,40),if(p.discountPct>0) Positioned(top:6,left:6,child:_badge('-${p.discountPct}%'))]),
    const SizedBox(height:6),
    Text(pName(p),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13)),
    Text('${_fmt(p.price)} $cur',style:TextStyle(fontSize:15,fontWeight:FontWeight.bold,color:settings.accentColor)),
    if(p.oldPrice!=null&&p.oldPrice!>p.price) Text(_fmt(p.oldPrice!),style:const TextStyle(fontSize:11,color:Colors.grey,decoration:TextDecoration.lineThrough)),
  ])));

  Widget _soldLine(Product p){
    final parts=<Widget>[];
    if(p.sold>0) parts.add(Text('+${_fmtSold(p.sold)} ${tr('مبيع','vendus','sold')}',style:const TextStyle(fontSize:12,color:Colors.black54)));
    if(p.stock<=0) { parts.add(Text(tr('نفد المخزون','Epuise','Out of stock'),style:const TextStyle(fontSize:12,color:Color(0xFFE53935),fontWeight:FontWeight.w600))); }
    else if(p.stock<=5) { parts.add(Text('${tr('بقي','Plus que','Only')} ${p.stock}',style:const TextStyle(fontSize:12,color:Color(0xFFEF6C00),fontWeight:FontWeight.w600))); }
    return Wrap(spacing:8,children:parts);
  }

  Widget _productCard(Product p){
    final isFav=fav.contains(p.id); final out=p.stock<=0;
    return InkWell(borderRadius:BorderRadius.circular(14),onTap:()=>_productDetails(p),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      AspectRatio(aspectRatio:1,child:Stack(children:[
        Positioned.fill(child:_prodImage(p,300,56,radius:14)),
        if(p.isNew) Positioned(top:8,right:8,child:_tagBadge(tr('جديد','Nouveau','New'),const Color(0xFF00897B))),
        Positioned(top:4,left:4,child:InkWell(onTap:()=>_toggleFav(p),child:Container(padding:const EdgeInsets.all(6),decoration:const BoxDecoration(color:Color(0xB3FFFFFF),shape:BoxShape.circle),child:Icon(isFav?Icons.favorite:Icons.favorite_border,size:18,color:isFav?const Color(0xFFE91E63):Colors.grey.shade700)))),
      ])),
      const SizedBox(height:6),
      Text(pName(p),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13.5,height:1.25)),
      const SizedBox(height:4),
      Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
        Expanded(child:Wrap(crossAxisAlignment:WrapCrossAlignment.end,spacing:6,children:[
          Text('${_fmt(p.price)} $cur',style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800,color:Color(0xFF212121))),
          if(p.oldPrice!=null&&p.oldPrice!>p.price) Text(_fmt(p.oldPrice!),style:const TextStyle(fontSize:11.5,color:Colors.grey,decoration:TextDecoration.lineThrough)),
          if(p.discountPct>0) Text('-${p.discountPct}%',style:const TextStyle(fontSize:12,color:Color(0xFFE53935),fontWeight:FontWeight.bold)),
        ])),
        InkWell(onTap:out?null:()=>_addToCart(p),child:Container(width:32,height:32,decoration:BoxDecoration(color:out?Colors.grey.shade400:const Color(0xFF212121),shape:BoxShape.circle),child:const Icon(Icons.add_shopping_cart,color:Colors.white,size:17))),
      ]),
      const SizedBox(height:2),
      _soldLine(p),
    ]));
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
    Text(settings.address,textAlign:TextAlign.center,style:const TextStyle(color:Colors.grey,fontSize:12.5)),
  ]));

  Widget _store(){
    var list=products.where((p)=>p.available).toList();
    if(filterCat=='__fav__') list=list.where((p)=>fav.contains(p.id)).toList();
    else if(filterCat=='__deals__') list=list.where((p)=>p.discountPct>0).toList();
    else if(filterCat!='الكل') list=list.where((p)=>p.cat==filterCat).toList();
    if(search.isNotEmpty){ final q=search.toLowerCase(); list=list.where((p)=>p.nameAr.contains(search)||p.nameFr.toLowerCase().contains(q)||p.nameEn.toLowerCase().contains(q)).toList(); }
    if(onlyInStock) list=list.where((p)=>p.stock>0).toList();
    switch(sortBy){
      case 'new': list=list.reversed.toList(); break;
      case 'price_asc': list.sort((a,b)=>a.price.compareTo(b.price)); break;
      case 'price_desc': list.sort((a,b)=>b.price.compareTo(a.price)); break;
      case 'sold': list.sort((a,b)=>b.sold.compareTo(a.sold)); break;
      case 'discount': list.sort((a,b)=>b.discountPct.compareTo(a.discountPct)); break;
    }
    final browsing=filterCat=='الكل'&&search.isEmpty&&sortBy=='default'&&!onlyInStock;
    return RefreshIndicator(onRefresh:_refresh,child:CustomScrollView(physics:const AlwaysScrollableScrollPhysics(),slivers:[
      SliverToBoxAdapter(child:_searchBar()),
      if(browsing) SliverToBoxAdapter(child:_promoRow()),
      SliverToBoxAdapter(child:_categoryTabs()),
      if(list.isEmpty) SliverFillRemaining(hasScrollBody:false,child:_emptyState())
      else SliverPadding(padding:const EdgeInsets.fromLTRB(10,4,10,0),sliver:SliverGrid(gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:0.58,crossAxisSpacing:10,mainAxisSpacing:12),delegate:SliverChildBuilderDelegate((c,i)=>_productCard(list[i]),childCount:list.length))),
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
                if(p.sold>0) _pill('+${_fmtSold(p.sold)} ${tr('مبيع','vendus','sold')}',const Color(0xFF6A1B9A)),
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
    final q=adminSearchCtl.text.trim().toLowerCase();
    var list=products.where((p)=>q.isEmpty||p.nameAr.toLowerCase().contains(q)||p.nameFr.toLowerCase().contains(q)||p.nameEn.toLowerCase().contains(q)).toList();
    if(adminCat!='all') list=list.where((p)=>p.cat==adminCat).toList();
    final low=products.where((p)=>p.stock>0&&p.stock<=5).length; final out=products.where((p)=>p.stock<=0).length; final hidden=products.where((p)=>!p.available).length;
    if(adminStock=='low') list=list.where((p)=>p.stock>0&&p.stock<=5).toList();
    else if(adminStock=='out') list=list.where((p)=>p.stock<=0).toList();
    else if(adminStock=='hidden') list=list.where((p)=>!p.available).toList();
    Widget chip(String k,String label,int n)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text('$label ($n)'),selected:adminStock==k,onSelected:(_)=>setState(()=>adminStock=k)));
    Widget catChip(String k)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(k=='all'?tr('كل الأصناف','Toutes','All categories'):'${settings.catIcons[k]??''} ${catTr(k)}'),selected:adminCat==k,onSelected:(_)=>setState(()=>adminCat=k)));
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(12,10,12,4),child:Row(children:[
        Expanded(child:TextField(controller:adminSearchCtl,onChanged:(_)=>setState((){}),decoration:InputDecoration(hintText:tr('ابحث في المنتجات...','Rechercher...','Search products...'),prefixIcon:const Icon(Icons.search),isDense:true,contentPadding:const EdgeInsets.symmetric(vertical:12)))),
        const SizedBox(width:8),
        SizedBox(height:48,child:ElevatedButton.icon(onPressed:()=>_openProductForm(null),icon:const Icon(Icons.add),label:Text(tr('جديد','Nouveau','New')))),
      ])),
      SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[
        chip('all',tr('الكل','Tous','All'),products.length),chip('low',tr('منخفض','Bas','Low'),low),chip('out',tr('نفد','Epuise','Out'),out),chip('hidden',tr('مخفي','Masque','Hidden'),hidden),
      ])),
      SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[catChip('all'),...settings.categories.map(catChip)])),
      Expanded(child:list.isEmpty?Center(child:Text(tr('لا توجد منتجات مطابقة','Aucun produit','No matching products'))):RefreshIndicator(onRefresh:_refresh,child:ListView.builder(padding:const EdgeInsets.fromLTRB(12,6,12,16),itemCount:list.length,itemBuilder:(c,i)=>_adminTile(list[i])))),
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

  void _openTeam(){ navKey.currentState?.push(MaterialPageRoute(builder:(c)=>TeamPage(tr:tr,errText:_errMsg,lang:lang,mainColor:settings.mainColor,accentColor:settings.accentColor))); }
  void _openAudit(){ navKey.currentState?.push(MaterialPageRoute(builder:(c)=>AuditPage(tr:tr,errText:_errMsg,lang:lang,mainColor:settings.mainColor))); }
  Future<void> _addProduct() async { var nAr='',nFr='',nEn='',cat=settings.categories.isEmpty?'عام':settings.categories.first,pr=''; await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('منتج جديد','Nouveau produit','New product')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(decoration:InputDecoration(labelText:tr('الاسم بالعربية','Nom AR','Name in Arabic')),onChanged:(v)=>nAr=v),TextField(decoration:InputDecoration(labelText:tr('الاسم بالفرنسية','Nom FR','Name in French')),onChanged:(v)=>nFr=v),TextField(decoration:InputDecoration(labelText:tr('الاسم بالإنجليزية','Nom EN','Name in English')),onChanged:(v)=>nEn=v),DropdownButtonFormField<String>(value:cat,decoration:InputDecoration(labelText:tr('الصنف / المجال','Categorie','Category')),items:settings.categories.map((x)=>DropdownMenuItem(value:x,child:Text(catTr(x)))).toList(),onChanged:(v)=>cat=v??cat),TextField(decoration:InputDecoration(labelText:tr('السعر','Prix','Price')),keyboardType:TextInputType.number,onChanged:(v)=>pr=v)]),actions:[TextButton(onPressed:(){ if(nAr.isNotEmpty){ _insertProduct(nAr,nFr,nEn,cat,double.tryParse(pr)??0); } Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save')))])); }
  Future<void> _editProduct(Product p) async {
    final prC=TextEditingController(text:_fmt(p.price)), oldC=TextEditingController(text:p.oldPrice==null?'':_fmt(p.oldPrice!)), stC=TextEditingController(text:p.stock.toString()), dArC=TextEditingController(text:p.descAr), dFrC=TextEditingController(text:p.descFr);
    await showDialog(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('تعديل المنتج','Modifier','Edit product')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:prC,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('السعر','Prix','Price'))),
      const SizedBox(height:8),
      TextField(controller:oldC,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('السعر قبل الخصم (اختياري)','Ancien prix (optionnel)','Old price (optional)'))),
      const SizedBox(height:8),
      TextField(controller:stC,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('المخزون','Stock','Stock'))),
      const SizedBox(height:8),
      TextField(controller:dArC,maxLines:3,decoration:InputDecoration(labelText:tr('الوصف بالعربية','Description AR','Description (Arabic)'))),
      const SizedBox(height:8),
      TextField(controller:dFrC,maxLines:3,decoration:InputDecoration(labelText:tr('الوصف بالفرنسية','Description FR','Description (French)'))),
    ])),actions:[
      TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إلغاء','Annuler','Cancel'))),
      ElevatedButton(onPressed:(){ _updateProduct(p,double.tryParse(prC.text)??p.price,int.tryParse(stC.text)??p.stock,double.tryParse(oldC.text),dArC.text.trim(),dFrC.text.trim()); Navigator.pop(c);},child:Text(tr('حفظ','Enregistrer','Save'))),
    ]));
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
    _field(tr('اسم المتجر بالعربية','Nom AR','Store name AR'),settings.storeAr,(v)=>settings.storeAr=v),
    _field(tr('اسم المتجر بالفرنسية','Nom FR','Store name FR'),settings.storeFr,(v)=>settings.storeFr=v),
    _field(tr('اسم المتجر بالإنجليزية','Nom EN','Store name EN'),settings.storeEn,(v)=>settings.storeEn=v),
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
  void renameCat(int i,String v){ v=v.trim(); if(v.isEmpty||settings.categories[i]==v) return; final old=settings.categories[i]; settings.categories[i]=v; for(final p in products) if(p.cat==old) p.cat=v; if(settings.catIcons.containsKey(old)) settings.catIcons[v]=settings.catIcons.remove(old)!; if(filterCat==old) filterCat=v; if(isManager) _enqueue(() async { await sb.from('products').update({'cat':v}).eq('cat',old); }); _save(); }
  void addCat(){ setState(()=>settings.categories.add('${tr('مجال جديد','Nouvelle categorie','New category')} ${settings.categories.length+1}')); _save(); }
  void deleteCat(int i){ if(settings.categories.length<=1) return; setState(()=>settings.categories.removeAt(i)); _save(); }
  Future<void> openLink(String u) async { u=u.trim(); if(u.isEmpty){ toast(tr('أضف الرابط أولا في المشرف العام','Ajoutez le lien','Add the link first in Super Admin')); return; } if(!u.startsWith('http')) u='https://'+u; final uri=Uri.parse(u); try{ final ok=await launchUrl(uri,mode:LaunchMode.externalApplication); if(!ok) toast(tr('تعذر فتح الرابط، انسخ الطلب وأرسله يدويا','Lien impossible a ouvrir','Could not open the link, copy the request and send it manually')); }catch(_){ toast(tr('تعذر فتح الرابط، انسخ الطلب وأرسله يدويا','Lien impossible a ouvrir','Could not open the link, copy the request and send it manually')); } }
  Future<void> shareCampaign(Product? p) async {
    final store=lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn);
    final links=[settings.facebook,settings.tiktok,settings.instagram,settings.youtube,settings.website].where((e)=>e.trim().isNotEmpty).join(' \n');
    final text=p==null ? '${settings.logoEmoji} $store\n${tr('تسوّقوا الآن على SellOra','Achetez maintenant sur SellOra','Shop now on SellOra')}\n📍 Morocco\nWhatsApp: ${settings.whatsapp}\n$links' : '${settings.logoEmoji} $store\n${p.icon} ${pName(p)}\n${p.price} $cur\n${pDesc(p)}\n${tr('متوفر الآن على SellOra','Disponible sur SellOra','Available now on SellOra')}\n📍 Morocco\nWhatsApp: ${settings.whatsapp}\n$links';
    if(!mounted) return;
    Widget item(IconData icon,String label,Color color,VoidCallback onTap)=>InkWell(
      onTap:onTap,borderRadius:BorderRadius.circular(16),
      child:SizedBox(width:72,child:Column(mainAxisSize:MainAxisSize.min,children:[
        Container(width:56,height:56,decoration:BoxDecoration(color:color,shape:BoxShape.circle,boxShadow:[BoxShadow(color:color.withOpacity(0.35),blurRadius:10,offset:const Offset(0,4))]),child:Icon(icon,color:Colors.white,size:27)),
        const SizedBox(height:7),
        Text(label,textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12.5,fontWeight:FontWeight.w600,color:Color(0xFF37474F))),
      ])));
    showModalBottomSheet(context:ctx,isScrollControlled:true,backgroundColor:Colors.transparent,builder:(c)=>Directionality(
      textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,
      child:Container(
        decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(28))),
        padding:const EdgeInsets.fromLTRB(20,12,20,28),
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Center(child:Container(width:44,height:5,decoration:BoxDecoration(color:Colors.grey.shade300,borderRadius:BorderRadius.circular(3)))),
          const SizedBox(height:16),
          Row(children:[
            Container(width:42,height:42,decoration:BoxDecoration(color:settings.mainColor.withOpacity(0.12),borderRadius:BorderRadius.circular(13)),child:Icon(Icons.share_outlined,color:settings.mainColor)),
            const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(tr('مشاركة الحملة','Partager la campagne','Share campaign'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:Color(0xFF1A1A2E))),
              Text(tr('اختر أين تريد النشر','Choisissez ou publier','Choose where to post'),style:TextStyle(fontSize:13,color:Colors.grey.shade600)),
            ])),
            IconButton(icon:const Icon(Icons.close,color:Colors.grey),onPressed:()=>Navigator.pop(c)),
          ]),
          const SizedBox(height:16),
          Container(
            padding:const EdgeInsets.all(16),
            decoration:BoxDecoration(color:const Color(0xFFF7F9F8),borderRadius:BorderRadius.circular(18),border:Border.all(color:Colors.grey.shade200)),
            child:SelectableText(text,style:const TextStyle(fontSize:14.5,height:1.55,color:Color(0xFF263238))),
          ),
          const SizedBox(height:22),
          Wrap(alignment:WrapAlignment.spaceEvenly,spacing:8,runSpacing:18,children:[
            item(Icons.chat,'WhatsApp',const Color(0xFF25D366),()=>openLink('https://wa.me/?text='+Uri.encodeComponent(text))),
            item(Icons.facebook,'Facebook',const Color(0xFF1877F2),()=>openLink('https://www.facebook.com/sharer/sharer.php?u='+Uri.encodeComponent(settings.facebook.isEmpty?settings.website:settings.facebook)+'&quote='+Uri.encodeComponent(text))),
            item(Icons.camera_alt,'Instagram',const Color(0xFFE1306C),()=>openLink(settings.instagram.isEmpty?'https://www.instagram.com':settings.instagram)),
            item(Icons.music_note,'TikTok',const Color(0xFF111111),()=>openLink(settings.tiktok.isEmpty?'https://www.tiktok.com/upload':settings.tiktok)),
            item(Icons.copy,tr('نسخ النص','Copier','Copy'),const Color(0xFF607D8B),() async { await Clipboard.setData(ClipboardData(text:text)); toast(tr('تم نسخ نص المشاركة','Texte copie','Share text copied')); }),
          ]),
          const SizedBox(height:14),
          Text(tr('لـ Instagram و TikTok: انسخ النص أولاً ثم الصقه في المنشور','Pour Instagram et TikTok : copiez le texte puis collez-le','For Instagram and TikTok: copy the text first, then paste it'),textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Colors.grey.shade500)),
        ]),
      )));
  }
  void _openAdmin()=>setState(()=>tab=3);

  // ===================== قاعدة البيانات والحسابات =====================
  String _errMsg(Object e){
    var m=(e is PostgrestException)?e.message:((e is AuthException)?e.message:e.toString());
    if(m.contains('row-level security')||m.contains('not allowed')) m=tr('ليست لديك صلاحية لهذه العملية','Action non autorisee','You do not have permission');
    else if(m.contains('SocketException')||m.contains('Failed host lookup')||m.contains('ClientException')) m=tr('لا يوجد اتصال بالإنترنت','Pas de connexion internet','No internet connection');
    else if(m.contains('Invalid login credentials')) m=tr('البريد أو كلمة السر غير صحيحة','Email ou mot de passe incorrect','Wrong email or password');
    else if(m.contains('foreign key')||m.contains('23503')) m=tr('لا يمكن الحذف لوجود سجلات مرتبطة به','Suppression impossible: donnees liees','Cannot delete: linked records exist');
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
    final rl={'owner':tr('مالك المنصة','Proprietaire','Company Owner'),'admin':tr('مشرف عام','Super Admin','Super Admin'),'manager':tr('مدير','Gerant','Manager'),'accountant':tr('مسيّر','Gestionnaire','Operator'),'customer':tr('عميل','Client','Customer')}[role]??role;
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
  Future<void> _updateProduct(Product p,double price,int stock,double? oldPrice,String dAr,String dFr) async {
    try{
      await sb.from('products').update({'price':price,'stock':stock,'old_price':oldPrice,'desc_ar':dAr,'desc_fr':dFr}).eq('id',p.id);
      setState((){ p.price=price; p.stock=stock; p.oldPrice=oldPrice; p.descAr=dAr; p.descFr=dFr; }); await _cache();
    }catch(e){ _err(e); }
  }
  Future<void> _deleteProduct(Product p) async {
    final ok=await showDialog<bool>(context:ctx,builder:(c)=>AlertDialog(title:Text(tr('حذف المنتج؟','Supprimer ?','Delete product?')),content:Text(pName(p)),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Annuler','Cancel'))),ElevatedButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('حذف','Supprimer','Delete')))]));
    if(ok!=true) return;
    try{ await sb.from('products').delete().eq('id',p.id); setState((){ products.remove(p); cart.remove(p.id); }); await _cache(); }catch(e){ _err(e); }
  }
  Future<void> _insertCustomer(String n,String ph) async {
    try{ final r=await sb.from('customers').insert({'name':n,'phone':ph}).select().single(); setState(()=>customers.add(Customer.fromDb(Map<String,dynamic>.from(r)))); }catch(e){ _err(e); }
  }
  Future<void> _insertTx(String type,String desc,String amt,[String cat='عام']) async {
    final a=double.tryParse(amt)??0;
    if(a<=0){ toast(tr('أدخل مبلغا صحيحا','Entrez un montant valide','Enter a valid amount')); return; }
    try{ final r=await sb.from('transactions').insert({'type':type,'cat':cat,'description':desc,'amount':a,'created_by':sb.auth.currentUser?.id}).select().single(); setState(()=>txs.insert(0,Tx.fromDb(Map<String,dynamic>.from(r)))); }catch(e){ _err(e); }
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

  // ===================== صفحات التنقل السفلي =====================
  void _bellTap(){
    if(isStaff){ setState((){ tab=1; adminSection=2; orderFilter='new'; }); }
    else if(loggedIn){ _myOrders(); }
    else { _authDialog(); }
  }

  Widget _body(){
    switch(tab){
      case 1: return _adminArea();
      case 4: return _categoriesPage();
      case 5: return _cartPage();
      case 6: return _accountPage();
      default: return _store();
    }
  }

  Widget _adminShell(Widget child){
    Widget chip(int id,IconData ic,String label)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(avatar:Icon(ic,size:18,color:tab==id?Colors.white:Colors.black54),label:Text(label),selected:tab==id,onSelected:(_)=>setState(()=>tab=id)));
    return Column(children:[
      SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.fromLTRB(8,8,8,4),child:Row(children:[
        if(isManager) chip(1,Icons.inventory_2_outlined,tr('المنتجات','Produits','Products')),
        if(isStaff) chip(2,Icons.receipt_long_outlined,tr('الطلبات والمحاسبة','Commandes et compta','Orders and accounting')),
        if(isAdmin) chip(3,Icons.admin_panel_settings_outlined,tr('الإعدادات والفريق','Reglages et equipe','Settings and team')),
      ])),
      Expanded(child:child),
    ]);
  }

  Widget _qtyBtn(IconData ic,VoidCallback onTap)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(20),child:Container(padding:const EdgeInsets.all(6),decoration:BoxDecoration(border:Border.all(color:Colors.grey.shade300),shape:BoxShape.circle),child:Icon(ic,size:18)));

  Widget _cartPage(){
    final items=cart.entries.where((e)=>products.any((x)=>x.id==e.key)).toList();
    final acc=settings.accentColor; final main=settings.mainColor;
    if(items.isEmpty) return Center(child:Padding(padding:const EdgeInsets.all(32),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      Container(width:110,height:110,decoration:BoxDecoration(color:acc.withOpacity(0.12),shape:BoxShape.circle),child:Icon(Icons.shopping_cart_outlined,size:52,color:acc)),
      const SizedBox(height:18),
      Text(tr('سلتك فارغة','Votre panier est vide','Your cart is empty'),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w800,color:Color(0xFF1A1A2E))),
      const SizedBox(height:6),
      Text(tr('أضف منتجات من المتجر لتبدأ','Ajoutez des produits pour commencer','Add products to get started'),style:TextStyle(color:Colors.grey.shade600)),
      const SizedBox(height:20),
      SizedBox(height:52,child:ElevatedButton.icon(onPressed:()=>setState(()=>tab=0),style:ElevatedButton.styleFrom(backgroundColor:acc,foregroundColor:Colors.white,elevation:0,padding:const EdgeInsets.symmetric(horizontal:26),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),icon:const Icon(Icons.storefront_outlined),label:Text(tr('تسوّق الآن','Commencer','Start shopping'),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w700)))),
    ])));
    Widget sumRow(String label,String value,{bool bold=false})=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
      Text(label,style:TextStyle(fontSize:bold?16:14,color:bold?const Color(0xFF1A1A2E):Colors.grey.shade600,fontWeight:bold?FontWeight.w800:FontWeight.w500)),
      const Spacer(),
      Text(value,style:TextStyle(fontSize:bold?20:14.5,color:bold?acc:const Color(0xFF37474F),fontWeight:FontWeight.w900)),
    ]));
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,14,16,4),child:Row(children:[
        Container(width:44,height:44,decoration:BoxDecoration(color:acc.withOpacity(0.13),borderRadius:BorderRadius.circular(14)),child:Icon(Icons.shopping_cart_outlined,color:acc)),
        const SizedBox(width:11),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(tr('سلة التسوق','Mon panier','Shopping cart'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:Color(0xFF1A1A2E))),
          Text('${items.length} ${tr('منتج','produits','products')} • $cartCount ${tr('قطعة','articles','items')}',style:TextStyle(fontSize:12.5,color:Colors.grey.shade600)),
        ])),
        TextButton.icon(
          onPressed:()async{
            final ok=await showDialog<bool>(context:ctx,builder:(c)=>Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:AlertDialog(
              shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20)),
              title:Text(tr('إفراغ السلة؟','Vider le panier ?','Clear the cart?')),
              content:Text(tr('ستحذف كل المنتجات من السلة.','Tous les produits seront retires.','All products will be removed.')),
              actions:[
                TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Annuler','Cancel'))),
                ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFE53935),foregroundColor:Colors.white),onPressed:()=>Navigator.pop(c,true),child:Text(tr('إفراغ','Vider','Clear'))),
              ],
            )));
            if(ok==true) setState(()=>cart.clear());
          },
          icon:const Icon(Icons.delete_sweep_outlined,size:19,color:Color(0xFFE53935)),
          label:Text(tr('إفراغ','Vider','Clear'),style:const TextStyle(color:Color(0xFFE53935),fontWeight:FontWeight.w700)),
        ),
      ])),
      Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(12,8,12,12),children:[
        ...items.map((e){
          final p=products.firstWhere((x)=>x.id==e.key);
          return Container(
            margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(12),
            decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20),border:Border.all(color:Colors.grey.shade200),boxShadow:[BoxShadow(color:Colors.black.withOpacity(0.04),blurRadius:10,offset:const Offset(0,3))]),
            child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              SizedBox(width:86,height:86,child:_prodImage(p,86,36,radius:16)),
              const SizedBox(width:12),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Expanded(child:Text(pName(p),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15.5,color:Color(0xFF1A1A2E)))),
                  InkWell(
                    onTap:()=>setState(()=>cart.remove(p.id)),borderRadius:BorderRadius.circular(10),
                    child:Container(width:34,height:34,decoration:BoxDecoration(color:const Color(0xFFE53935).withOpacity(0.09),borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.delete_outline,size:19,color:Color(0xFFE53935))),
                  ),
                ]),
                const SizedBox(height:5),
                _pill(catTr(p.cat),catColor(p.cat)),
                const SizedBox(height:9),
                Row(children:[
                  Container(
                    decoration:BoxDecoration(color:const Color(0xFFF7F9F8),borderRadius:BorderRadius.circular(24),border:Border.all(color:Colors.grey.shade200)),
                    child:Row(mainAxisSize:MainAxisSize.min,children:[
                      IconButton(visualDensity:VisualDensity.compact,icon:const Icon(Icons.remove,size:19),onPressed:()=>setState((){ if(e.value>1){ cart[p.id]=e.value-1; } else { cart.remove(p.id); } })),
                      Text('${e.value}',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:16)),
                      IconButton(visualDensity:VisualDensity.compact,icon:Icon(Icons.add,size:19,color:main),onPressed:(){ if(e.value<p.stock){ setState(()=>cart[p.id]=e.value+1); } else { toast('${tr('الكمية المتاحة:','Stock disponible:','Available:')} ${p.stock}'); } }),
                    ]),
                  ),
                  const Spacer(),
                  Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
                    Text('${_fmt(p.price*e.value)} $cur',style:TextStyle(fontWeight:FontWeight.w900,fontSize:17,color:acc)),
                    if(e.value>1) Text('${_fmt(p.price)} × ${e.value}',style:TextStyle(fontSize:11.5,color:Colors.grey.shade500)),
                  ]),
                ]),
              ])),
            ]),
          );
        }),
        Container(
          padding:const EdgeInsets.fromLTRB(16,12,16,12),
          decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20),border:Border.all(color:Colors.grey.shade200)),
          child:Column(children:[
            Row(children:[Icon(Icons.receipt_long_outlined,size:19,color:main),const SizedBox(width:7),Text(tr('ملخص الطلب','Resume','Order summary'),style:const TextStyle(fontSize:15.5,fontWeight:FontWeight.w800,color:Color(0xFF1A1A2E)))]),
            const SizedBox(height:6),
            sumRow(tr('عدد المنتجات','Produits','Products'),'$cartCount'),
            sumRow(tr('المجموع الفرعي','Sous-total','Subtotal'),'${_fmt(cartTotal)} $cur'),
            if(!isStaff) sumRow(tr('التوصيل','Livraison','Delivery'),tr('يُحدد عند التأكيد','A confirmer','Set on confirmation')),
            Divider(height:18,color:Colors.grey.shade200),
            sumRow(tr('المجموع','Total','Total'),'${_fmt(cartTotal)} $cur',bold:true),
          ]),
        ),
        const SizedBox(height:10),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          Icon(Icons.verified_user_outlined,size:16,color:main),const SizedBox(width:5),
          Text(isStaff?tr('البيع يُسجّل في المحاسبة والمخزون تلقائياً','Vente enregistree automatiquement','Sale is recorded in accounting and stock automatically'):tr('الدفع عند الاستلام','Paiement a la livraison','Cash on delivery'),style:TextStyle(fontSize:12,color:Colors.grey.shade600)),
        ]),
      ])),
      Container(padding:const EdgeInsets.fromLTRB(16,12,16,14),decoration:const BoxDecoration(color:Colors.white,boxShadow:[BoxShadow(color:Color(0x1A000000),blurRadius:12,offset:Offset(0,-3))]),child:Row(children:[
        Expanded(flex:3,child:SizedBox(height:54,child:ElevatedButton.icon(
          onPressed:()=>checkout(false),
          style:ElevatedButton.styleFrom(backgroundColor:acc,foregroundColor:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
          icon:Icon(isStaff?Icons.payments_outlined:Icons.check_circle_outline,size:21),
          label:Text(isStaff?tr('دفع فوري','Paiement','Pay now'):tr('تأكيد الطلب','Confirmer la commande','Confirm order'),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w800)),
        ))),
        if(isStaff) ...[const SizedBox(width:10),Expanded(flex:2,child:SizedBox(height:54,child:OutlinedButton.icon(
          onPressed:()=>checkout(true),
          style:OutlinedButton.styleFrom(foregroundColor:main,side:BorderSide(color:main,width:1.5),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
          icon:const Icon(Icons.person_outline,size:20),
          label:Text(tr('دين على زبون','Dette client','Customer debt'),style:const TextStyle(fontSize:15,fontWeight:FontWeight.w700)),
        )))],
      ])),
    ]);
  }

  Widget _acctTile(IconData ic,String title,VoidCallback onTap,{Color? color,String? sub})=>Container(margin:const EdgeInsets.fromLTRB(12,0,12,8),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),child:ListTile(leading:Icon(ic,color:color??const Color(0xFF212121)),title:Text(title,style:TextStyle(fontWeight:FontWeight.w600,color:color)),subtitle:sub==null?null:Text(sub),trailing:const Icon(Icons.arrow_forward_ios,size:15,color:Colors.grey),onTap:onTap));

  Future<void> _pickMyPhoto() async {
    final u=sb.auth.currentUser; if(u==null){ _authDialog(); return; }
    final act=await showModalBottomSheet<String>(context:ctx,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.photo_camera),title:Text(tr('التقاط صورة','Prendre une photo','Take a photo')),onTap:()=>Navigator.pop(c,'camera')),
      ListTile(leading:const Icon(Icons.photo_library),title:Text(tr('اختيار من المعرض','Depuis la galerie','Choose from gallery')),onTap:()=>Navigator.pop(c,'gallery')),
      if(userPhoto.isNotEmpty) ListTile(leading:const Icon(Icons.delete_outline,color:Color(0xFFE53935)),title:Text(tr('حذف صورتي','Supprimer ma photo','Remove my photo'),style:const TextStyle(color:Color(0xFFE53935))),onTap:()=>Navigator.pop(c,'delete')),
    ])));
    if(act==null) return;
    final p=await SharedPreferences.getInstance();
    if(act=='delete'){
      setState(()=>userPhoto=''); await p.remove('user_photo_'+u.id);
      try{ await sb.from('profiles').update({'avatar_photo':''}).eq('id',u.id); }catch(_){}
      toast(tr('تم حذف الصورة','Photo supprimee','Photo removed')); return;
    }
    try{
      final f=await ImagePicker().pickImage(source:act=='camera'?ImageSource.camera:ImageSource.gallery,maxWidth:600,maxHeight:600,imageQuality:72);
      if(f==null) return;
      final b=base64Encode(await f.readAsBytes());
      setState(()=>userPhoto=b); await p.setString('user_photo_'+u.id,b);
      try{ await sb.from('profiles').update({'avatar_photo':b}).eq('id',u.id); }catch(_){}
      toast(tr('تم حفظ صورتك','Photo enregistree','Your photo is saved'));
    }catch(e){ _err(e); }
  }
  Widget _acctIcon(IconData ic,String label,VoidCallback onTap)=>Expanded(child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(12),child:Padding(padding:const EdgeInsets.symmetric(vertical:10,horizontal:2),child:Column(children:[Icon(ic,size:30,color:const Color(0xFF191919)),const SizedBox(height:7),Text(label,textAlign:TextAlign.center,maxLines:2,style:const TextStyle(fontSize:11.5,height:1.15,color:Color(0xFF191919)))]))));
  Widget _accountPage(){
    final u=sb.auth.currentUser;
    final rl={'owner':tr('مالك المنصة','Proprietaire','Company Owner'),'admin':tr('مشرف عام','Super Admin','Super Admin'),'manager':tr('مدير','Gerant','Manager'),'accountant':tr('مسيّر','Gestionnaire','Operator'),'customer':tr('عميل','Client','Customer')}[role]??'';
    final name=userName.isNotEmpty?userName:(u?.email??'');
    final initial=name.isEmpty?'?':name.substring(0,1).toUpperCase();
    final storeName=lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn);
    void needLogin(VoidCallback f){ if(loggedIn){ f(); } else { _authDialog(); } }
    return ListView(padding:const EdgeInsets.only(bottom:24),children:[
      // ===== الرأس الأحمر الكبير بحال الصورة =====
      Container(color:const Color(0xFFE60012),child:Stack(children:[
        PositionedDirectional(end:-18,bottom:-34,child:Transform.rotate(angle:-0.5,child:Container(width:190,height:150,color:const Color(0xFFFFB800)))),
        PositionedDirectional(end:8,bottom:2,child:Text(settings.logoEmoji,style:const TextStyle(fontSize:104))),
        PositionedDirectional(end:64,top:74,child:Transform.rotate(angle:lang==0?0.28:-0.28,child:Container(padding:const EdgeInsets.symmetric(horizontal:16,vertical:9),decoration:BoxDecoration(color:const Color(0xFFFFD6DE),borderRadius:BorderRadius.circular(10)),child:Column(children:[Text(tr('حتى','Jusqu\'à','Up to'),style:const TextStyle(color:Color(0xFFB00020),fontSize:13)),const Text('-70%',style:TextStyle(color:Color(0xFFB00020),fontSize:27,fontWeight:FontWeight.w900,height:1)),Text(tr('عرض الترحيب','Offre bienvenue','Welcome offer'),style:const TextStyle(color:Color(0xFFB00020),fontSize:11.5))])))),
        Padding(padding:const EdgeInsets.fromLTRB(18,14,18,30),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(mainAxisAlignment:MainAxisAlignment.end,children:[
            InkWell(onTap:(){ setState(()=>lang=(lang+1)%3); _save(); },child:Container(width:38,height:38,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:Colors.white,width:1.6)),child:const Center(child:Text('🇲🇦',style:TextStyle(fontSize:19))))),
            const SizedBox(width:18),
            InkWell(onTap:_settingsPage,child:const Icon(Icons.settings_outlined,color:Colors.white,size:31)),
            const SizedBox(width:18),
            InkWell(onTap:()=>toast(tr('لا إشعارات جديدة','Aucune notification','No notifications')),child:const Icon(Icons.notifications_none,color:Colors.white,size:32)),
          ]),
          const SizedBox(height:26),
          if(u==null) ...[
            Text(tr('أهلا بك في','Bienvenue sur','Welcome to'),style:const TextStyle(color:Colors.white,fontSize:34,fontWeight:FontWeight.w900,height:1.05)),
            Text(storeName,style:const TextStyle(color:Colors.white,fontSize:40,fontWeight:FontWeight.w900,height:1.05)),
            const SizedBox(height:12),
            SizedBox(width:235,child:Text(tr('أول طلب ديالك يبدأ بثمن صغير، وافتح متجرك وبيع للزبناء في المغرب كامل','Votre première commande commence à petit prix, ouvrez aussi votre boutique','Your first order starts at a small price, open your own store too'),style:const TextStyle(color:Colors.white,fontSize:14.5,height:1.35))),
            const SizedBox(height:20),
            ElevatedButton(onPressed:_authDialog,style:ElevatedButton.styleFrom(backgroundColor:Colors.black,foregroundColor:Colors.white,padding:const EdgeInsets.symmetric(horizontal:26,vertical:15),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(30))),child:Text(tr('إنشاء حساب أو تسجيل الدخول','Inscription ou connexion','Sign up or sign in'),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w700))),
          ] else ...[
            Row(children:[
              GestureDetector(onTap:_pickMyPhoto,child:Stack(children:[CircleAvatar(radius:34,backgroundColor:Colors.white,backgroundImage:userPhoto.isEmpty?null:MemoryImage(base64Decode(userPhoto)),child:userPhoto.isEmpty?Text(initial,style:const TextStyle(fontSize:27,fontWeight:FontWeight.bold,color:Color(0xFFE60012))):null),PositionedDirectional(end:0,bottom:0,child:Container(padding:const EdgeInsets.all(4),decoration:BoxDecoration(color:Colors.black,shape:BoxShape.circle,border:Border.all(color:Colors.white,width:2)),child:const Icon(Icons.photo_camera,size:14,color:Colors.white)))])),
              const SizedBox(width:14),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w900)),
                Text(u.email??'',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Color(0xE6FFFFFF),fontSize:13.5)),
                const SizedBox(height:7),
                Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:3),decoration:BoxDecoration(color:Colors.black,borderRadius:BorderRadius.circular(20)),child:Text(rl,style:const TextStyle(color:Colors.white,fontSize:12.5,fontWeight:FontWeight.w700))),
              ])),
            ]),
            const SizedBox(height:18),
            Text('$storeName · ${tr('المغرب','Maroc','Morocco')}',style:const TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.w700)),
          ],
        ])),
      ])),
      // ===== Mes commandes =====
      Container(color:Colors.white,padding:const EdgeInsets.fromLTRB(16,16,16,4),child:Column(children:[
        Row(children:[Expanded(child:Text(tr('طلباتي','Mes commandes','My orders'),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w800))),InkWell(onTap:()=>needLogin(_myOrders),child:Row(children:[Text(tr('عرض الكل','Voir tout','View all'),style:const TextStyle(color:Colors.grey,fontSize:14)),const Icon(Icons.chevron_right,color:Colors.grey,size:19)]))]),
        const SizedBox(height:8),
        Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          _acctIcon(Icons.credit_card_outlined,tr('غير مدفوعة','Non-payées','Unpaid'),()=>needLogin(_myOrders)),
          _acctIcon(Icons.inventory_2_outlined,tr('في انتظار الشحن','En attente d\'expédition','Awaiting shipment'),()=>needLogin(_myOrders)),
          _acctIcon(Icons.local_shipping_outlined,tr('تم شحنها','Expédiées','Shipped'),()=>needLogin(_myOrders)),
          _acctIcon(Icons.rate_review_outlined,tr('أضف تقييما','Ajouter un avis','Add a review'),()=>needLogin(_myOrders)),
          _acctIcon(Icons.assignment_return_outlined,tr('الإرجاع','Retour','Returns'),()=>needLogin(_myOrders)),
        ]),
      ])),
      const SizedBox(height:10),
      Container(color:Colors.white,padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        _acctIcon(Icons.history,tr('السجل','Historique','History'),()=>needLogin(_myOrders)),
        _acctIcon(Icons.favorite_border,'${tr('المفضلة','Liste de favoris','Favorites')} (${fav.length})',(){ setState((){ filterCat='__fav__'; tab=0; }); }),
        _acctIcon(Icons.confirmation_number_outlined,tr('الكوبونات','Coupons','Coupons'),()=>toast(tr('لا كوبونات حاليا','Aucun coupon','No coupons yet'))),
        _acctIcon(Icons.storefront_outlined,tr('المتاجر المتابَعة','Boutiques suivies','Followed stores'),(){ setState(()=>tab=0); }),
      ])),
      const SizedBox(height:12),
      // ===== بانر العروض =====
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:InkWell(onTap:(){ setState(()=>tab=0); },borderRadius:BorderRadius.circular(14),child:Container(padding:const EdgeInsets.fromLTRB(16,14,16,14),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFE60012),Color(0xFFFF3D00)]),borderRadius:BorderRadius.circular(14)),child:Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(tr('عروض SellOra · متاجر المغرب','Offres SellOra · Boutiques du Maroc','SellOra offers · Morocco stores'),style:const TextStyle(color:Color(0xFFFFD54F),fontSize:13,fontWeight:FontWeight.w700)),
          const SizedBox(height:6),
          Row(children:[Text(tr('حتى','JUSQU\'À','UP TO'),style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w700)),const SizedBox(width:8),const Text('-60%',style:TextStyle(color:Color(0xFFFFD54F),fontSize:42,fontWeight:FontWeight.w900,height:1)),const SizedBox(width:8),const CircleAvatar(radius:13,backgroundColor:Colors.white,child:Icon(Icons.chevron_right,size:18,color:Color(0xFFE60012)))]),
        ])),
        Text(settings.logoEmoji,style:const TextStyle(fontSize:62)),
      ])))),
      const SizedBox(height:12),
      // ===== بطاقتان =====
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        Expanded(child:InkWell(onTap:(){ setState(()=>tab=0); },borderRadius:BorderRadius.circular(14),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFFFF8D6),borderRadius:BorderRadius.circular(14)),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('اشترِ من المتاجر','Acheter en boutique','Shop the stores'),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15)),Text(tr('عروض رائجة','Promo populaire','Popular deals'),style:const TextStyle(color:Colors.grey,fontSize:12.5)),const SizedBox(height:8),Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20),border:Border.all(color:Color(0xFFFFD54F))),child:Text(tr('اكتشف','Découvrir','Discover'),style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12.5)))])),const Text('🛍️',style:TextStyle(fontSize:42))])))),
        const SizedBox(width:10),
        Expanded(child:InkWell(onTap:()=>needLogin(()=>showModalBottomSheet(context:ctx,isScrollControlled:true,builder:(_)=>StoreSwitcherSheet(onStoreChanged:_refresh))),borderRadius:BorderRadius.circular(14),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFFFEAF1),borderRadius:BorderRadius.circular(14)),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('افتح متجرك','Ouvrir ma boutique','Open your store'),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15)),Text(tr('ابدأ البيع اليوم','Vendez dès aujourd\'hui','Start selling today'),style:const TextStyle(color:Colors.grey,fontSize:12.5)),const SizedBox(height:8),Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20)),child:Text(tr('ابدأ','Commencer','Start'),style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12.5)))])),const Text('🏪',style:TextStyle(fontSize:42))])))),
      ])),
      const SizedBox(height:14),
      if(isStaff) _acctTile(Icons.dashboard_customize_outlined,tr('لوحة الإدارة','Espace gestion','Management panel'),(){ setState((){ tab=1; adminSection=0; }); }),
      _acctTile(Icons.settings_outlined,tr('الإعدادات','Paramètres','Settings'),_settingsPage,sub:tr('اللغة، العملة، الخصوصية...','Langue, devise, confidentialité...','Language, currency, privacy...')),
      if(loggedIn) _acctTile(Icons.logout,tr('تسجيل الخروج','Deconnexion','Sign out'),() async { await sb.auth.signOut(); tab=0; await _refresh(); },color:const Color(0xFFE53935)),
      const SizedBox(height:14),
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        Expanded(child:OutlinedButton.icon(onPressed:(){ setState(()=>lang=(lang+1)%3); _save(); },icon:const Icon(Icons.language,size:20),label:Text('${tr('اللغة','Langue','Language')}: ${lang==0?'العربية':(lang==1?'Francais':'English')}',style:const TextStyle(fontWeight:FontWeight.w700)),style:OutlinedButton.styleFrom(backgroundColor:Colors.white,foregroundColor:const Color(0xFF212121),padding:const EdgeInsets.symmetric(vertical:14),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),side:BorderSide.none))),
        const SizedBox(width:10),
        Expanded(child:ElevatedButton.icon(onPressed:()=>shareCampaign(null),icon:const Icon(Icons.share_outlined,size:20),label:Text(tr('مشاركة المتجر','Partager','Share'),style:const TextStyle(fontWeight:FontWeight.w700)),style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFE60012),foregroundColor:Colors.white,padding:const EdgeInsets.symmetric(vertical:14),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))))),
      ])),
    ]);
  }


  // ===================== صفحة الإعدادات Paramètres =====================
  void _infoDialog(String title,String body){
    showDialog(context:ctx,builder:(c)=>Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:AlertDialog(
      title:Text(title,style:const TextStyle(fontWeight:FontWeight.bold)),
      content:SingleChildScrollView(child:Text(body,style:const TextStyle(height:1.6))),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:Text(tr('إغلاق','Fermer','Close')))],
    )));
  }

  void _settingsPage(){
    bool notifOn=true;
    SharedPreferences.getInstance().then((p)=>notifOn=p.getBool('notif_on')??true);
    Widget row(IconData ic,String title,{String? value,VoidCallback? onTap,Widget? trailing})=>ListTile(
      leading:Icon(ic,color:settings.accentColor),
      title:Text(title,style:const TextStyle(fontSize:16)),
      trailing:trailing??(value!=null?Text(value,style:const TextStyle(color:Colors.grey,fontSize:15)):const Icon(Icons.arrow_forward_ios,size:15,color:Colors.grey)),
      onTap:onTap);
    Widget section(String t)=>Padding(padding:const EdgeInsets.fromLTRB(16,18,16,4),child:Text(t,style:TextStyle(color:settings.accentColor,fontWeight:FontWeight.w800,fontSize:13)));
    Navigator.push(ctx,MaterialPageRoute(builder:(c)=>Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:StatefulBuilder(builder:(c,setS)=>Scaffold(
      backgroundColor:const Color(0xFFF4F6F5),
      appBar:AppBar(backgroundColor:const Color(0xFF212121),foregroundColor:Colors.white,elevation:0,title:Text(tr('الإعدادات','Paramètres','Settings'),style:const TextStyle(fontWeight:FontWeight.bold))),
      body:ListView(children:[
        section(tr('عام','Général','General')),
        Container(color:Colors.white,child:Column(children:[
          row(Icons.payments_outlined,tr('العملة','Devise','Currency'),value:'MAD'),
          const Divider(height:1,indent:56),
          row(Icons.language,tr('اللغة','Langue','Language'),value:lang==0?'العربية':(lang==1?'Français':'English'),onTap:(){
            showDialog(context:c,builder:(d)=>Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:AlertDialog(
              title:Text(tr('اختر اللغة','Choisir la langue','Choose language')),
              content:Column(mainAxisSize:MainAxisSize.min,children:[
                for(final e in [[0,'العربية'],[1,'Français'],[2,'English']])
                  RadioListTile<int>(value:e[0] as int,groupValue:lang,title:Text(e[1] as String),activeColor:settings.accentColor,onChanged:(v){ if(v==null)return; setState(()=>lang=v); _save(); Navigator.pop(d); setS((){}); }),
              ]),
            )));
          }),
          const Divider(height:1,indent:56),
          row(Icons.notifications_outlined,tr('إعدادات الإشعارات','Paramètres de notifications','Notification settings'),trailing:Switch(value:notifOn,activeColor:settings.accentColor,onChanged:(v) async { setS(()=>notifOn=v); final p=await SharedPreferences.getInstance(); await p.setBool('notif_on',v); })),
        ])),
        section(tr('التطبيق','Application','App')),
        Container(color:Colors.white,child:Column(children:[
          row(Icons.cleaning_services_outlined,tr('مسح الكاش','Vider le cache','Clear cache'),onTap:() async {
            final p=await SharedPreferences.getInstance();
            await p.remove('c_products'); await p.remove('c_settings'); await p.remove('c_role');
            toast(tr('تم مسح الكاش','Cache vidé','Cache cleared')); _refresh();
          }),
          const Divider(height:1,indent:56),
          row(Icons.share_outlined,tr('مشاركة المتجر','Partager la boutique','Share the store'),onTap:()=>shareCampaign(null)),
          const Divider(height:1,indent:56),
          row(Icons.rate_review_outlined,tr('رأيك في SellOra','Avis sur SellOra','Feedback on SellOra'),onTap:()=>openLink('https://wa.me/212673774826?text=${Uri.encodeComponent(tr('مرحبا، عندي ملاحظة على تطبيق SellOra: ','Bonjour, j ai un avis sur SellOra : ','Hello, I have feedback on SellOra: '))}')),
        ])),
        section(tr('قانوني','Légal','Legal')),
        Container(color:Colors.white,child:Column(children:[
          row(Icons.privacy_tip_outlined,tr('سياسة الخصوصية','Politique de confidentialité','Privacy policy'),onTap:()=>_infoDialog(tr('سياسة الخصوصية','Politique de confidentialité','Privacy policy'),
            tr('نجمع فقط المعلومات اللازمة لمعالجة طلباتك: الاسم، رقم الهاتف، والعنوان. لا نبيع بياناتك لأي طرف ثالث. يمكنك طلب حذف حسابك وبياناتك في أي وقت عبر واتساب.',
               'Nous collectons uniquement les informations nécessaires au traitement de vos commandes : nom, téléphone et adresse. Nous ne vendons pas vos données. Vous pouvez demander la suppression de votre compte à tout moment via WhatsApp.',
               'We only collect the information needed to process your orders: name, phone and address. We never sell your data. You can request deletion of your account at any time via WhatsApp.'))),
          const Divider(height:1,indent:56),
          row(Icons.gavel_outlined,tr('المعلومات القانونية','Informations légales','Legal information'),onTap:()=>_infoDialog(tr('المعلومات القانونية','Informations légales','Legal information'),
            tr('SellOra منصة متاجر إلكترونية مغربية. كل متجر مسؤول عن منتجاته وأسعاره وتوصيله. الدفع عند الاستلام أو بالبطاقة حسب المتجر. للاستفسار: واتساب 0673774826.',
               'SellOra est une plateforme de boutiques marocaine. Chaque boutique est responsable de ses produits, prix et livraison. Paiement à la livraison ou par carte selon la boutique. Contact WhatsApp : 0673774826.',
               'SellOra is a Moroccan store platform. Each store is responsible for its products, prices and delivery. Cash on delivery or card depending on the store. WhatsApp: 0673774826.'))),
          const Divider(height:1,indent:56),
          row(Icons.info_outline,tr('حول SellOra','À propos de SellOra','About SellOra'),value:'1.0.0'),
        ])),
        const SizedBox(height:34),
        Center(child:Column(children:[
          Text(settings.logoEmoji,style:const TextStyle(fontSize:44)),
          const SizedBox(height:4),
          Text('SellOra',style:TextStyle(fontSize:26,fontWeight:FontWeight.w900,color:settings.accentColor)),
          const SizedBox(height:4),
          Text('${tr('الإصدار','Version','Version')} 1.0.0',style:const TextStyle(color:Colors.grey)),
          const SizedBox(height:6),
          const Text('© 2026 SellOra\nMorocco',textAlign:TextAlign.center,style:TextStyle(color:Colors.black54,fontSize:12.5)),
        ])),
        const SizedBox(height:40),
      ]),
    )))));
  }

  Widget _categoriesPage(){
    final cats=settings.categories.where((c)=>isStaff||products.any((p)=>p.available&&p.cat==c)).toList();
    if(cats.isEmpty) return Center(child:Text(tr('لا توجد أصناف بعد','Aucune categorie','No categories yet')));
    if(!cats.contains(_catSel)) _catSel=cats.first;
    final list=products.where((p)=>p.available&&p.cat==_catSel).toList();
    return Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(width:92,color:Colors.white,child:ListView(children:cats.map((c){
        final sel=c==_catSel;
        return InkWell(onTap:()=>setState(()=>_catSel=c),child:Container(padding:const EdgeInsets.symmetric(vertical:14,horizontal:4),decoration:BoxDecoration(color:sel?const Color(0xFFF4F7F6):Colors.white,border:BorderDirectional(end:BorderSide(color:sel?settings.accentColor:Colors.transparent,width:3))),child:Column(children:[
          Text(settings.catIcons[c]??'🛍️',style:const TextStyle(fontSize:26)),
          const SizedBox(height:4),
          Text(catTr(c),textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:12,fontWeight:sel?FontWeight.bold:FontWeight.normal,color:sel?settings.accentColor:Colors.black87)),
        ])));
      }).toList())),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Padding(padding:const EdgeInsets.fromLTRB(14,12,14,4),child:Text('${catTr(_catSel)} (${list.length})',style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold))),
        Expanded(child:list.isEmpty?Center(child:Text(tr('لا توجد منتجات في هذا الصنف','Aucun produit','No products in this category'))):GridView.builder(padding:const EdgeInsets.fromLTRB(10,4,10,16),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:0.5,crossAxisSpacing:8,mainAxisSpacing:10),itemCount:list.length,itemBuilder:(c,i)=>_productCard(list[i]))),
      ])),
    ]);
  }

  // ===================== لوحة الإدارة (مركز القيادة) =====================
  bool _canSection(int s)=>s==1?isManager:((s==2||s==3||s==4)?isStaff:isAdmin);
  bool _sameDay(String? iso,DateTime d){ final x=DateTime.tryParse(iso??'')?.toLocal(); return x!=null&&x.year==d.year&&x.month==d.month&&x.day==d.day; }
  bool _live(Map<String,dynamic> o)=>o['status']!='cancelled'&&o['status']!='returned';
  double _orderTotal(Map<String,dynamic> o)=>(o['total'] as num).toDouble();
  String _roleLabel(String r)=>{'owner':tr('مالك المنصة','Proprietaire','Company Owner'),'admin':tr('مشرف عام','Super Admin','Super Admin'),'manager':tr('مدير','Gerant','Manager'),'accountant':tr('مسيّر','Gestionnaire','Operator'),'customer':tr('عميل','Client','Customer')}[r]??r;

  Future<void> _open(String url) async { final u=Uri.parse(url); try{ await launchUrl(u,mode:LaunchMode.externalApplication); }catch(_){} }
  Future<bool> _confirmAsk(String msg) async {
    final r=await showDialog<bool>(context:ctx,builder:(c)=>AlertDialog(content:Text(msg),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Annuler','Cancel'))),ElevatedButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('تأكيد','Confirmer','Confirm')))]));
    return r==true;
  }

  Widget _panel(String title,IconData ic,List<Widget> children)=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),boxShadow:const [BoxShadow(color:Color(0x14000000),blurRadius:10,offset:Offset(0,3))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Icon(ic,color:settings.accentColor,size:22),const SizedBox(width:8),Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16))]),
    const SizedBox(height:12),
    ...children,
  ]));

  Widget _kpi(IconData ic,String label,String value,Color c,VoidCallback onTap)=>Expanded(child:InkWell(borderRadius:BorderRadius.circular(18),onTap:onTap,child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),boxShadow:const [BoxShadow(color:Color(0x14000000),blurRadius:10,offset:Offset(0,3))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:c.withOpacity(0.12),shape:BoxShape.circle),child:Icon(ic,color:c,size:22)),
    const SizedBox(height:10),
    Text(value,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:21,fontWeight:FontWeight.w900)),
    const SizedBox(height:2),
    Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.grey,fontSize:12.5)),
  ]))));

  Widget _miniStatText(String label,String value,Color c)=>Expanded(child:Column(children:[
    Text(value,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:17,fontWeight:FontWeight.w900,color:c)),
    const SizedBox(height:2),
    Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.grey,fontSize:12)),
  ]));
  Widget _miniStat(String label,double v,Color c)=>_miniStatText(label,'${_fmt(v)} $cur',c);

  Widget _alertRow(IconData ic,Color c,String text,VoidCallback? onTap)=>InkWell(borderRadius:BorderRadius.circular(12),onTap:onTap,child:Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Row(children:[
    Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(color:c.withOpacity(0.12),shape:BoxShape.circle),child:Icon(ic,color:c,size:20)),
    const SizedBox(width:10),
    Expanded(child:Text(text,style:const TextStyle(fontWeight:FontWeight.w600))),
    if(onTap!=null) const Icon(Icons.chevron_right,color:Colors.grey),
  ])));

  Widget _quick(IconData ic,String label,Color c,VoidCallback onTap)=>Expanded(child:InkWell(borderRadius:BorderRadius.circular(14),onTap:onTap,child:Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Column(children:[
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:c.withOpacity(0.12),shape:BoxShape.circle),child:Icon(ic,color:c,size:26)),
    const SizedBox(height:6),
    Text(label,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600)),
  ]))));

  Widget _secTile(IconData ic,String label,Color c,VoidCallback onTap,{int badge=0})=>InkWell(borderRadius:BorderRadius.circular(18),onTap:onTap,child:Container(decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),boxShadow:const [BoxShadow(color:Color(0x14000000),blurRadius:10,offset:Offset(0,3))]),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    Badge(isLabelVisible:badge>0,label:Text('$badge'),child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:c.withOpacity(0.12),shape:BoxShape.circle),child:Icon(ic,color:c,size:28))),
    const SizedBox(height:8),
    Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:Text(label,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w700))),
  ])));

  Widget _storePlanCard() {
    final plan = (storeInfo?['effective_plan'] ?? 'free').toString().toUpperCase();
    final usage = storeInfo?['usage'] is Map ? Map<String, dynamic>.from(storeInfo!['usage']) : null;
    final limits = storeInfo?['limits'] is Map ? Map<String, dynamic>.from(storeInfo!['limits']) : null;
    final prodUsed = usage?['products'] ?? products.length;
    final prodMax = limits?['products'];
    final memUsed = usage?['members'] ?? 0;
    final memMax = limits?['members'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF6A1B9A).withOpacity(0.12), shape: BoxShape.circle),
            child: const Icon(Icons.workspace_premium_outlined, color: Color(0xFF6A1B9A), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${tr('الباقة الحالية:', 'Forfait actuel:', 'Current plan:')} $plan',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '${tr('المنتجات:', 'Produits:', 'Products:')} $prodUsed/${prodMax ?? '∞'}  •  ${tr('الأعضاء:', 'Membres:', 'Members:')} $memUsed/${memMax ?? '∞'}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12.5),
                ),
              ],
            ),
          ),
          _pill(
            storeInfo?['status'] == 'active' ? tr('نشط', 'Actif', 'Active') : tr('موقوف', 'Suspendu', 'Suspended'),
            storeInfo?['status'] == 'active' ? const Color(0xFF2E7D32) : const Color(0xFFE53935),
          ),
        ],
      ),
    );
  }

  void _plansPage(){
    final plans=[('FREE','0',['حتى 20 منتج','طلبات واتساب','زبناء وديون']),('PRO','99',['منتجات أكثر','أعضاء فريق حتى 10','تقارير ومحاسبة','صور منتجات حتى 5']),('BUSINESS','199',['كل مزايا PRO','أعضاء أكثر','أولوية الدعم','حملات تسويقية'])];
    final current=(storeInfo?['effective_plan']??'free').toString().toUpperCase();
    Navigator.of(ctx).push(MaterialPageRoute(builder:(c)=>Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:Scaffold(
      appBar:AppBar(title:Text(tr('باقات الاشتراك','Forfaits','Subscription plans'))),
      body:ListView(padding:const EdgeInsets.all(16),children:[
        Text('${tr('باقتك الحالية:','Votre forfait:','Your current plan:')} $current',style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
        const SizedBox(height:16),
        ...plans.map((pl)=>Card(margin:const EdgeInsets.only(bottom:14),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:BorderSide(color:current==pl.$1?settings.mainColor:Colors.transparent,width:2)),child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Text(pl.$1,style:const TextStyle(fontSize:22,fontWeight:FontWeight.w900)),const Spacer(),if(current==pl.$1) _pill(tr('الحالية','Actuel','Current'),settings.mainColor)]),
          Text('${pl.$2} $cur / ${tr('شهر','mois','month')}',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:settings.accentColor)),
          const SizedBox(height:10),
          ...pl.$3.map((f)=>Padding(padding:const EdgeInsets.only(bottom:6),child:Row(children:[const Icon(Icons.check_circle,color:Colors.green,size:19),const SizedBox(width:8),Text(f)]))),
          const SizedBox(height:10),
          SizedBox(width:double.infinity,height:48,child:ElevatedButton(onPressed:current==pl.$1?null:()=>_payPlan(pl.$1,pl.$2),child:Text(current==pl.$1?tr('باقتك الحالية','Forfait actuel','Current plan'):tr('اختيار ودفع','Choisir et payer','Choose and pay')))),
        ])))),
      ])))));
  }
  void _payPlan(String plan,String price){
    final store=lang==0?settings.storeAr:settings.storeFr;
    final msg='${tr('السلام عليكم، أريد الاشتراك في باقة','Bonjour, je veux le forfait','Hello, I want the plan')} $plan (${price} $cur/${tr('شهر','mois','month')}) ${tr('لمتجر','pour','for')} $store.';
    showModalBottomSheet(context:ctx,isScrollControlled:true,builder:(c)=>Padding(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('${tr('الدفع لباقة','Paiement','Payment for')} $plan',style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),SelectableText(msg),const SizedBox(height:14),
      ElevatedButton.icon(onPressed:() async { await Clipboard.setData(ClipboardData(text:msg)); toast(tr('تم نسخ طلب الاشتراك','Demande copiee','Copied')); },icon:const Icon(Icons.copy),label:Text(tr('نسخ طلب الاشتراك','Copier','Copy request'))),
      const SizedBox(height:8),
      ElevatedButton.icon(onPressed:()=>openLink('https://wa.me/$kOwnerWhatsApp?text='+Uri.encodeComponent(msg)),icon:const Icon(Icons.chat),label:Text(tr('إرسال عبر واتساب والدفع','WhatsApp','Send via WhatsApp and pay'))),
    ])));
  }
  void _ownerPage(){
    List<Map<String,dynamic>> stores=[]; String? err; bool started=false; var query='';
    Navigator.of(ctx).push(MaterialPageRoute(builder:(c)=>Directionality(textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,child:StatefulBuilder(builder:(c,setS){
      if(!started){ started=true; () async {
        try{ final all=await sb.from('stores').select(); stores=(all as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList(); }
        catch(e){ err=e.toString(); }
        if(c.mounted) setS((){});
      }(); }
      final list=stores.where((s)=>query.isEmpty||'${s['name']} ${s['slug']}'.toLowerCase().contains(query)).toList();
      final active=stores.where((s)=>s['status']=='active').length;
      return Scaffold(
        appBar:AppBar(title:Text(tr('👑 مالك المنصة','Proprietaire','Company Owner'))),
        body:ListView(padding:const EdgeInsets.all(16),children:[
          Card(color:const Color(0xFF1B2A4A),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18)),child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(tr('👑 مالك المنصة','Proprietaire','Company Owner'),style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900)),
            const SizedBox(height:4),
            Text(tr('التحكم الكامل: كل المتاجر وباقاتها وترتيبها وتحديث التطبيق. المشرف العام يتحكم في متجره فقط، وتحته المدير والمسيّر.','Controle total','Full control over all stores and plans. Each supervisor controls only his store.'),style:const TextStyle(color:Colors.white70)),
            const SizedBox(height:10),
            Text('${tr('إصدار التطبيق:','Version:','App version:')} $kAppVersion',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),
            const SizedBox(height:8),
            ElevatedButton.icon(onPressed:()=>openLink('https://github.com/eladdy78-creator/Maktaba-eladdy/releases'),icon:const Icon(Icons.system_update),label:Text(tr('تحديث التطبيق','Mettre a jour','Update app'))),
          ]))),
          const SizedBox(height:14),
          Row(children:[_statChip(Icons.storefront,'${stores.length}',tr('كل المتاجر','Boutiques','All stores'),const Color(0xFF0091EA)),const SizedBox(width:10),_statChip(Icons.check_circle,'$active',tr('نشطة','Actives','Active'),const Color(0xFF00A676))]),
          const SizedBox(height:10),
          Wrap(spacing:8,children:['free','pro','business'].map((pl)=>Chip(avatar:const Icon(Icons.workspace_premium,size:16),label:Text('${pl.toUpperCase()}: ${stores.where((s)=>(s['plan']??'free')==pl).length}'))).toList()),
          const SizedBox(height:14),
          TextField(decoration:InputDecoration(hintText:tr('ابحث عن متجر...','Rechercher...','Search...'),prefixIcon:const Icon(Icons.search)),onChanged:(v)=>setS(()=>query=v.trim().toLowerCase())),
          const SizedBox(height:14),
          if(err!=null) Text(err!,style:const TextStyle(color:Colors.red))
          else if(stores.isEmpty) const Center(child:Padding(padding:EdgeInsets.all(30),child:CircularProgressIndicator()))
          else ...list.map((s){
            var plan=(s['plan']??'free').toString(); if(!['free','pro','business'].contains(plan)) plan='free';
            var status=(s['status']??'active').toString(); if(!['active','suspended'].contains(status)) status='active';
            return Card(margin:const EdgeInsets.only(bottom:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[GestureDetector(onTap:() async { final f=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:600,maxHeight:600,imageQuality:75); if(f!=null){ final b=base64Encode(await f.readAsBytes()); try{ await sb.from('stores').update({'logo_photo':b}).eq('id',s['id']); s['logo_photo']=b; setS((){}); }catch(e){ _err(e); } } },child:CircleAvatar(radius:24,backgroundImage:(s['logo_photo']??'').toString().isEmpty?null:MemoryImage(base64Decode(s['logo_photo'].toString())),child:(s['logo_photo']??'').toString().isEmpty?const Icon(Icons.storefront_outlined):null)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text((s['name']??s['slug']??s['id']).toString(),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),Text('${s['slug']??''}',style:const TextStyle(color:Colors.grey,fontSize:12.5))])),_pill(status=='active'?tr('نشط','Actif','Active'):tr('موقوف','Suspendu','Suspended'),status=='active'?Colors.green:Colors.red)]),
              const SizedBox(height:14),
              Row(children:[
                Expanded(child:DropdownButtonFormField<String>(value:plan,decoration:InputDecoration(labelText:tr('الباقة','Forfait','Plan')),items:['free','pro','business'].map((x)=>DropdownMenuItem(value:x,child:Text(x.toUpperCase()))).toList(),onChanged:(v) async { if(v==null) return; try{ await sb.from('stores').update({'plan':v}).eq('id',s['id']); s['plan']=v; toast(tr('تم تحديث الباقة','Forfait mis a jour','Plan updated')); setS((){}); }catch(e){ _err(e); } })),
                const SizedBox(width:10),
                Expanded(child:DropdownButtonFormField<String>(value:status,decoration:InputDecoration(labelText:tr('الحالة','Statut','Status')),items:[DropdownMenuItem(value:'active',child:Text(tr('نشط','Actif','Active'))),DropdownMenuItem(value:'suspended',child:Text(tr('موقوف','Suspendu','Suspended')))].toList(),onChanged:(v) async { if(v==null) return; try{ await sb.from('stores').update({'status':v}).eq('id',s['id']); s['status']=v; toast(tr('تم تحديث الحالة','Statut mis a jour','Status updated')); setS((){}); }catch(e){ _err(e); } })),
              ]),
              TextButton.icon(onPressed:() async { applyStoreHeader(s['id']?.toString()); await _refresh(); if(c.mounted) Navigator.pop(c); },icon:const Icon(Icons.swap_horiz),label:Text(tr('الدخول إلى هذا المتجر','Ouvrir','Open this store'))),
            ])));
          }),
        ]));
    }))));
  }

  Widget _adminArea(){
    if(adminSection==0) return _adminHome();
    final titles={1:tr('المنتجات','Produits','Products'),2:tr('الطلبات','Commandes','Orders'),3:tr('الزبناء والديون','Clients et dettes','Customers and debts'),4:tr('المحاسبة','Comptabilite','Accounting'),5:tr('إعدادات المتجر','Reglages boutique','Store settings'),6:tr('المظهر','Apparence','Appearance'),7:tr('الأصناف','Categories','Categories')};
    Widget body;
    if(!_canSection(adminSection)){ body=Center(child:Text(tr('ليست لديك صلاحية لهذا القسم','Acces refuse','You do not have access to this section'))); }
    else {
      switch(adminSection){
        case 1: body=_adminProducts(); break;
        case 2: body=_ordersSection(); break;
        case 3: body=_customersSection(); break;
        case 4: body=_accountingSection(); break;
        case 5: body=_storeSettingsSection(); break;
        case 6: body=_appearanceSection(); break;
        default: body=_categoriesSection();
      }
    }
    return Column(children:[
      Container(color:Colors.white,padding:const EdgeInsets.fromLTRB(4,4,12,4),child:Row(children:[
        IconButton(icon:const Icon(Icons.arrow_back),tooltip:tr('رجوع','Retour','Back'),onPressed:()=>setState(()=>adminSection=0)),
        Text(titles[adminSection]??'',style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
      ])),
      Expanded(child:body),
    ]);
  }

  Widget _adminHome(){
    final now=DateTime.now();
    final newOrders=orders.where((o)=>o['status']=='new').length;
    final todaySales=orders.where((o)=>_sameDay(o['created_at'] as String?,now)&&_live(o)).fold<double>(0,(a,o)=>a+_orderTotal(o));
    final low=products.where((p)=>p.stock<=5).length;
    final out=products.where((p)=>p.stock<=0).length;
    final debtors=customers.where((c)=>c.debt>0).length;
    final month='${now.year}-${now.month.toString().padLeft(2,'0')}';
    final inc=txs.where((x)=>x.type=='income'&&x.date.startsWith(month)).fold<double>(0,(a,x)=>a+x.amount);
    final exp=txs.where((x)=>x.type=='expense'&&x.date.startsWith(month)).fold<double>(0,(a,x)=>a+x.amount);
    final days=List.generate(7,(i)=>DateTime(now.year,now.month,now.day).subtract(Duration(days:6-i)));
    final sums=days.map((d)=>orders.where((o)=>_sameDay(o['created_at'] as String?,d)&&_live(o)).fold<double>(0,(a,o)=>a+_orderTotal(o))).toList();
    final maxS=sums.fold<double>(0,(a,b)=>b>a?b:a);
    final wd=lang==0?['أحد','إثن','ثلا','أرب','خمي','جمع','سبت']:(lang==1?['Dim','Lun','Mar','Mer','Jeu','Ven','Sam']:['Sun','Mon','Tue','Wed','Thu','Fri','Sat']);
    final alerts=<Widget>[];
    if(newOrders>0) alerts.add(_alertRow(Icons.notifications_active_outlined,const Color(0xFF1E88E5),'$newOrders ${tr('طلب جديد بانتظار المعالجة','commande(s) a traiter','new order(s) to process')}',()=>setState((){ adminSection=2; orderFilter='new'; })));
    if(out>0) alerts.add(_alertRow(Icons.remove_shopping_cart_outlined,const Color(0xFFE53935),'$out ${tr('منتج نفد من المخزون','produit(s) epuise(s)','product(s) out of stock')}',()=>setState((){ adminSection=1; adminStock='out'; })));
    if(debtors>0) alerts.add(_alertRow(Icons.people_outline,const Color(0xFFEF6C00),'$debtors ${tr('زبون عليهم ديون','client(s) avec dettes','customer(s) with debts')}',()=>setState(()=>adminSection=3)));
    if(alerts.isEmpty) alerts.add(_alertRow(Icons.check_circle_outline,const Color(0xFF2E7D32),tr('كل شيء على ما يرام ✨','Tout va bien ✨','All good ✨'),null));
    return ListView(padding:const EdgeInsets.fromLTRB(14,12,14,24),children:[
      Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${tr('مرحبا','Bonjour','Hello')} ${userName.isEmpty?'':userName} 👋',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:20,fontWeight:FontWeight.w800)),
          Text(tr('هذا ملخص متجرك اليوم','Resume de votre boutique','Your store summary today'),style:const TextStyle(color:Colors.grey)),
        ])),
        _pill(_roleLabel(role),settings.accentColor),
      ]),
      const SizedBox(height:14),
      if (storeInfo != null) _storePlanCard(),
      Row(children:[
        Expanded(child:ElevatedButton.icon(onPressed:_plansPage,icon:const Icon(Icons.workspace_premium_outlined),label:Text(tr('باقات الاشتراك','Forfaits','Subscription plans')))),
        if(isOwner) ...[const SizedBox(width:10),Expanded(child:OutlinedButton.icon(onPressed:_ownerPage,icon:const Icon(Icons.workspace_premium),label:Text(tr('مالك المنصة','Proprietaire','Company owner'))))],
      ]),
      const SizedBox(height:14),
      Row(children:[
        _kpi(Icons.notifications_active_outlined,tr('طلبات جديدة','Nouvelles commandes','New orders'),'$newOrders',const Color(0xFF1E88E5),()=>setState((){ adminSection=2; orderFilter='new'; })),
        const SizedBox(width:10),
        _kpi(Icons.payments_outlined,tr('مبيعات اليوم','Ventes du jour','Today sales'),'${_fmt(todaySales)} $cur',const Color(0xFF2E7D32),()=>setState((){ adminSection=2; orderFilter='all'; })),
      ]),
      const SizedBox(height:10),
      Row(children:[
        _kpi(Icons.inventory_2_outlined,tr('مخزون منخفض','Stock bas','Low stock'),'$low',const Color(0xFFEF6C00),()=>setState((){ adminSection=1; adminStock='low'; })),
        const SizedBox(width:10),
        _kpi(Icons.account_balance_wallet_outlined,tr('الديون','Dettes','Debts'),'${_fmt(totalDebt.toDouble())} $cur',const Color(0xFFE53935),()=>setState(()=>adminSection=3)),
      ]),
      const SizedBox(height:14),
      _panel(tr('تحتاج انتباهك','A traiter','Needs attention'),Icons.flag_outlined,alerts),
      _panel(tr('ملخص هذا الشهر','Resume du mois','This month'),Icons.insights_outlined,[
        Row(children:[
          _miniStat(tr('المداخيل','Revenus','Income'),inc,const Color(0xFF2E7D32)),
          _miniStat(tr('المصاريف','Depenses','Expenses'),exp,const Color(0xFFE53935)),
          _miniStat(tr('الربح','Benefice','Profit'),inc-exp,inc-exp>=0?const Color(0xFF1565C0):const Color(0xFFE53935)),
        ]),
      ]),
      _panel(tr('مبيعات آخر 7 أيام','Ventes sur 7 jours','Sales, last 7 days'),Icons.bar_chart_rounded,[
        SizedBox(height:130,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:List.generate(7,(i){
          final v=sums[i]; final h=maxS<=0?4.0:(4+(v/maxS)*84);
          return Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
            if(v>0) Text(_fmt(v),maxLines:1,style:const TextStyle(fontSize:10,color:Colors.black54)),
            const SizedBox(height:3),
            AnimatedContainer(duration:const Duration(milliseconds:400),height:h,margin:const EdgeInsets.symmetric(horizontal:6),decoration:BoxDecoration(color:i==6?settings.accentColor:settings.accentColor.withOpacity(0.35),borderRadius:BorderRadius.circular(6))),
            const SizedBox(height:4),
            Text(wd[days[i].weekday%7],style:const TextStyle(fontSize:11,color:Colors.grey)),
          ]));
        }))),
      ]),
      _panel(tr('إجراءات سريعة','Actions rapides','Quick actions'),Icons.bolt_outlined,[
        Row(children:[
          if(isManager) _quick(Icons.add_box_outlined,tr('منتج جديد','Nouveau produit','New product'),const Color(0xFF1565C0),()=>_openProductForm(null)),
          _quick(Icons.point_of_sale,tr('بيع سريع','Vente rapide','Quick sale'),const Color(0xFF2E7D32),()=>setState(()=>tab=0)),
          _quick(Icons.swap_vert_circle_outlined,tr('مدخول / مصروف','Revenu / depense','Income / expense'),const Color(0xFFEF6C00),_txSheet),
          _quick(Icons.person_add_alt_1_outlined,tr('زبون جديد','Nouveau client','New customer'),const Color(0xFF00897B),()=>_customerSheet(null)),
        ]),
      ]),
      const SizedBox(height:4),
      Text(tr('الأقسام','Sections','Sections'),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      GridView.count(crossAxisCount:3,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:1.0,children:[
        if(isManager) _secTile(Icons.inventory_2_outlined,tr('المنتجات','Produits','Products'),const Color(0xFF1565C0),()=>setState(()=>adminSection=1),badge:low),
        if(isStaff) _secTile(Icons.receipt_long_outlined,tr('الطلبات','Commandes','Orders'),const Color(0xFFEF6C00),()=>setState((){ adminSection=2; orderFilter='all'; }),badge:newOrders),
        if(isStaff) _secTile(Icons.people_alt_outlined,tr('الزبناء','Clients','Customers'),const Color(0xFF00897B),()=>setState(()=>adminSection=3)),
        if(isStaff) _secTile(Icons.account_balance_wallet_outlined,tr('المحاسبة','Compta','Accounting'),const Color(0xFF2E7D32),()=>setState(()=>adminSection=4)),
        if(isAdmin) _secTile(Icons.storefront_outlined,tr('إعدادات المتجر','Boutique','Store'),const Color(0xFF6A1B9A),()=>setState(()=>adminSection=5)),
        if(isAdmin) _secTile(Icons.palette_outlined,tr('المظهر','Apparence','Appearance'),const Color(0xFFE91E63),()=>setState(()=>adminSection=6)),
        if(isAdmin) _secTile(Icons.category_outlined,tr('الأصناف','Categories','Categories'),const Color(0xFF0091EA),()=>setState(()=>adminSection=7)),
        if(isAdmin) _secTile(Icons.groups_2_outlined,tr('الفريق','Equipe','Team'),const Color(0xFF5E35B1),_openTeam),
        if(isAdmin) _secTile(Icons.history,tr('سجل العمليات','Journal','Activity log'),const Color(0xFF455A64),_openAudit),
        if(isAdmin) _secTile(Icons.mail_outline,tr('نسخة احتياطية','Sauvegarde','Backup'),const Color(0xFF0288D1),backupGmail),
      ]),
    ]);
  }

  // ----- الطلبات -----
  Widget _ordersSection(){
    bool match(Map<String,dynamic> o,String k)=>k=='all'||(k=='closed'?!_live(o):o['status']==k);
    int cnt(String k)=>orders.where((o)=>match(o,k)).length;
    Widget chip(String k,String label)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text('$label (${cnt(k)})'),selected:orderFilter==k,onSelected:(_)=>setState(()=>orderFilter=k)));
    final list=orders.where((o)=>match(o,orderFilter)).toList();
    return Column(children:[
      SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.fromLTRB(8,10,8,6),child:Row(children:[
        chip('all',tr('الكل','Toutes','All')),chip('new',tr('جديد','Nouveau','New')),chip('preparing',tr('قيد التجهيز','Preparation','Preparing')),chip('shipped',tr('شُحن','Expediees','Shipped')),chip('delivered',tr('تم التسليم','Livrees','Delivered')),chip('closed',tr('ملغى / مرتجع','Annulees','Cancelled')),
      ])),
      Expanded(child:list.isEmpty?Center(child:Text(tr('لا توجد طلبات','Aucune commande','No orders'))):RefreshIndicator(onRefresh:_refresh,child:ListView.builder(padding:const EdgeInsets.fromLTRB(12,4,12,16),itemCount:list.length,itemBuilder:(c,i)=>_orderTile(list[i])))),
    ]);
  }

  String _intlPhone(String raw){
    var d=raw.replaceAll(RegExp(r'\D'),'');
    if(d.startsWith('00')){ d=d.substring(2); }
    else if(d.startsWith('0')){ final cc=settings.whatsapp.replaceAll(RegExp(r'\D'),''); final pre=cc.length>=11?cc.substring(0,3):''; d=pre+d.substring(1); }
    return d;
  }
  String _phoneFromNote(String note){ final m=RegExp(r'\+?\d[\d\s]{7,}').firstMatch(note); return m==null?'':m.group(0)!.trim(); }

  String _invoiceText(Map<String,dynamic> o){
    final store=lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn);
    final pay={'cod':tr('الدفع عند الاستلام','Paiement a la livraison','Cash on delivery'),'cash':tr('نقداً','Especes','Cash'),'debt':tr('دين على الزبون','Dette client','Customer debt')}[o['payment_method']]??'';
    final b=StringBuffer();
    b.writeln('🧾 *$store*');
    b.writeln('*${tr('فاتورة طلب','Facture commande','Order invoice')} #${_shortId(o)}*');
    b.writeln('🗓️ ${_dtStr(o['created_at'] as String?)}');
    b.writeln('━━━━━━━━━━━━━━');
    for(final i in ((o['order_items'] as List?)??[])){
      final m=i as Map;
      final qty=(m['qty'] as num).toInt(); final price=(m['price'] as num).toDouble();
      b.writeln('• *${m['name']}*');
      b.writeln('   $qty × ${_fmt(price)} $cur = *${_fmt(price*qty)} $cur*');
    }
    b.writeln('━━━━━━━━━━━━━━');
    b.writeln('💰 *${tr('المجموع','Total','Total')}: ${_fmt(_orderTotal(o))} $cur*');
    if(pay.isNotEmpty) b.writeln('💵 ${tr('طريقة الدفع','Paiement','Payment')}: $pay');
    final note=((o['note'] as String?)??'').trim();
    if(note.isNotEmpty) b.writeln('📝 $note');
    b.writeln('');
    b.writeln(tr('شكراً لثقتكم بنا 🙏','Merci pour votre confiance 🙏','Thank you for your trust 🙏'));
    if(settings.whatsapp.trim().isNotEmpty) b.writeln('📱 WhatsApp: ${settings.whatsapp.trim()}');
    b.writeln(tr('عبر SellOra','via SellOra','via SellOra'));
    return b.toString().trim();
  }


  Map<String,String> _buyerInfo(Map<String,dynamic> o){
    var name='',phone='',address='';
    final note=((o['note'] as String?)??'').trim();
    for(final part in note.split('|')){
      final s=part.trim(); final i=s.indexOf(':'); if(i<0) continue;
      final k=s.substring(0,i).trim().toLowerCase(); final v=s.substring(i+1).trim();
      if(['الاسم','nom','name','المشتري'].contains(k)) name=v;
      else if(['الهاتف','tel','téléphone','telephone','phone'].contains(k)) phone=v;
      else if(['العنوان','adresse','address'].contains(k)) address=v;
    }
    if(phone.isEmpty) phone=_phoneFromNote(note);
    final cid=(o['customer_id']??'').toString();
    if(cid.isNotEmpty){
      for(final c in customers){ if(c.id==cid){ if(name.isEmpty)name=c.name; if(phone.isEmpty)phone=c.phone; if(address.isEmpty)address=c.address; break; } }
    }
    return {'name':name,'phone':phone,'address':address};
  }

  Future<void> _printInvoice(Map<String,dynamic> o) async {
    final info=_buyerInfo(o);
    final nameCtl=TextEditingController(text:info['name']);
    final phoneCtl=TextEditingController(text:info['phone']);
    final addrCtl=TextEditingController(text:info['address']);
    final ok=await showDialog<bool>(context:ctx,builder:(c)=>Directionality(
      textDirection:lang==0?TextDirection.rtl:TextDirection.ltr,
      child:AlertDialog(
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20)),
        title:Text(tr('بيانات المشتري للفاتورة','Acheteur','Buyer details')),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          TextField(controller:nameCtl,decoration:InputDecoration(labelText:tr('اسم المشتري *','Nom de l acheteur *','Buyer name *'),prefixIcon:const Icon(Icons.person_outline))),
          const SizedBox(height:10),
          TextField(controller:phoneCtl,keyboardType:TextInputType.phone,decoration:InputDecoration(labelText:tr('رقم الهاتف *','Telephone *','Phone *'),prefixIcon:const Icon(Icons.phone_outlined))),
          const SizedBox(height:10),
          TextField(controller:addrCtl,maxLines:2,decoration:InputDecoration(labelText:tr('العنوان *','Adresse *','Address *'),prefixIcon:const Icon(Icons.location_on_outlined))),
        ])),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Annuler','Cancel'))),
          ElevatedButton.icon(onPressed:(){
            if(nameCtl.text.trim().isEmpty||phoneCtl.text.trim().isEmpty||addrCtl.text.trim().isEmpty){ toast(tr('املأ الاسم والهاتف والعنوان','Remplissez nom, telephone et adresse','Fill name, phone and address')); return; }
            Navigator.pop(c,true);
          },icon:const Icon(Icons.print_outlined),label:Text(tr('معاينة وطباعة','Apercu et impression','Preview & print'))),
        ],
      ),
    ));
    if(ok!=true) return;
    try{
      final bytes=await _invoicePdf(o,nameCtl.text.trim(),phoneCtl.text.trim(),addrCtl.text.trim());
      await Printing.layoutPdf(onLayout:(_)=>bytes,name:'SellOra-invoice-${_shortId(o)}.pdf');
    }catch(e){ _err(e); }
  }

  Future<Uint8List> _invoicePdf(Map<String,dynamic> o,String buyer,String phone,String address) async {
    final font=await PdfGoogleFonts.cairoRegular();
    final bold=await PdfGoogleFonts.cairoBold();
    final store=lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn);
    final pay={'cod':tr('الدفع عند الاستلام','Paiement a la livraison','Cash on delivery'),'cash':tr('نقداً','Especes','Cash'),'debt':tr('دين على الزبون','Dette client','Customer debt')}[o['payment_method']]??'';
    final items=((o['order_items'] as List?)??[]).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
    final total=_orderTotal(o);
    final accent=PdfColor.fromInt(settings.accentColor.value);
    final main=PdfColor.fromInt(settings.mainColor.value);
    pw.Widget cell(String s,{bool head=false,bool end=false})=>pw.Padding(
      padding:const pw.EdgeInsets.symmetric(horizontal:8,vertical:7),
      child:pw.Text(s,textAlign:end?pw.TextAlign.left:pw.TextAlign.right,style:pw.TextStyle(font:head?bold:font,fontSize:head?11:11.5,color:head?PdfColors.white:PdfColors.black)),
    );
    pw.Widget infoBox(String title,List<String> lines)=>pw.Expanded(child:pw.Container(
      padding:const pw.EdgeInsets.all(12),
      decoration:pw.BoxDecoration(border:pw.Border.all(color:PdfColors.grey300),borderRadius:pw.BorderRadius.circular(10)),
      child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
        pw.Text(title,style:pw.TextStyle(font:bold,fontSize:12,color:main)),
        pw.SizedBox(height:5),
        ...lines.where((e)=>e.trim().isNotEmpty).map((e)=>pw.Padding(padding:const pw.EdgeInsets.only(bottom:3),child:pw.Text(e,style:pw.TextStyle(font:font,fontSize:11.5)))),
      ]),
    ));
    final doc=pw.Document();
    doc.addPage(pw.Page(
      pageFormat:PdfPageFormat.a4,
      margin:const pw.EdgeInsets.all(36),
      build:(c)=>pw.Directionality(
        textDirection:lang==0?pw.TextDirection.rtl:pw.TextDirection.ltr,
        child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[
          pw.Row(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
            if(settings.logoPhoto.isNotEmpty) pw.Container(width:64,height:64,margin:const pw.EdgeInsets.only(left:12),child:pw.ClipRRect(horizontalRadius:12,verticalRadius:12,child:pw.Image(pw.MemoryImage(base64Decode(settings.logoPhoto)),fit:pw.BoxFit.cover))),
            pw.Expanded(child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
              pw.Text(store,style:pw.TextStyle(font:bold,fontSize:24,color:accent)),
              if(settings.address.isNotEmpty) pw.Text(settings.address,style:pw.TextStyle(font:font,fontSize:11,color:PdfColors.grey700)),
              pw.Text([if(settings.phone.isNotEmpty)settings.phone,if(settings.whatsapp.isNotEmpty)'WhatsApp: ${settings.whatsapp}',if(settings.gmail.isNotEmpty)settings.gmail].join('  •  '),style:pw.TextStyle(font:font,fontSize:10.5,color:PdfColors.grey700)),
            ])),
            pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.end,children:[
              pw.Text(tr('فاتورة','FACTURE','INVOICE'),style:pw.TextStyle(font:bold,fontSize:26,color:main)),
              pw.Text('${tr('رقم الفاتورة','N°','No.')} #${_shortId(o)}',style:pw.TextStyle(font:bold,fontSize:12)),
              pw.Text('${tr('التاريخ','Date','Date')}: ${_dtStr(o['created_at'] as String?)}',style:pw.TextStyle(font:font,fontSize:11)),
              if(pay.isNotEmpty) pw.Text('${tr('الدفع','Paiement','Payment')}: $pay',style:pw.TextStyle(font:font,fontSize:11)),
            ]),
          ]),
          pw.SizedBox(height:14),
          pw.Container(height:4,decoration:pw.BoxDecoration(color:accent,borderRadius:pw.BorderRadius.circular(4))),
          pw.SizedBox(height:16),
          pw.Row(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
            infoBox(tr('المشتري','Acheteur','Buyer'),[buyer,'${tr('الهاتف','Telephone','Phone')}: $phone','${tr('العنوان','Adresse','Address')}: $address']),
            pw.SizedBox(width:12),
            infoBox(tr('البائع','Vendeur','Seller'),[store,settings.address,[settings.phone,settings.whatsapp].where((e)=>e.isNotEmpty).join('  •  ')]),
          ]),
          pw.SizedBox(height:18),
          pw.Table(
            border:pw.TableBorder.all(color:PdfColors.grey300,width:0.7),
            columnWidths:{0:const pw.FlexColumnWidth(4),1:const pw.FlexColumnWidth(1),2:const pw.FlexColumnWidth(1.6),3:const pw.FlexColumnWidth(1.8)},
            children:[
              pw.TableRow(decoration:pw.BoxDecoration(color:main),children:[
                cell(tr('المنتج','Produit','Product'),head:true),
                cell(tr('الكمية','Qte','Qty'),head:true),
                cell(tr('ثمن الوحدة','Prix unitaire','Unit price'),head:true,end:true),
                cell(tr('المجموع','Total','Total'),head:true,end:true),
              ]),
              ...items.map((m){
                final qty=(m['qty'] as num).toInt(); final price=(m['price'] as num).toDouble();
                return pw.TableRow(children:[
                  cell('${m['name']}'),
                  cell('$qty'),
                  cell('${_fmt(price)} $cur',end:true),
                  cell('${_fmt(price*qty)} $cur',end:true),
                ]);
              }),
            ],
          ),
          pw.SizedBox(height:14),
          pw.Row(children:[
            pw.Expanded(child:pw.Text(tr('شكراً لثقتكم بنا.','Merci pour votre confiance.','Thank you for your trust.'),style:pw.TextStyle(font:font,fontSize:11,color:PdfColors.grey700))),
            pw.Container(width:230,padding:const pw.EdgeInsets.all(12),decoration:pw.BoxDecoration(color:PdfColors.grey100,borderRadius:pw.BorderRadius.circular(10)),child:pw.Column(children:[
              pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[pw.Text(tr('المجموع الفرعي','Sous-total','Subtotal'),style:pw.TextStyle(font:font,fontSize:11.5)),pw.Text('${_fmt(total)} $cur',style:pw.TextStyle(font:font,fontSize:11.5))]),
              pw.Divider(color:PdfColors.grey400),
              pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[pw.Text(tr('المجموع الإجمالي','Total general','Grand total'),style:pw.TextStyle(font:bold,fontSize:13)),pw.Text('${_fmt(total)} $cur',style:pw.TextStyle(font:bold,fontSize:15,color:accent))]),
            ])),
          ]),
          pw.Spacer(),
          pw.Row(children:[
            pw.Expanded(child:pw.Column(children:[pw.Container(height:1,color:PdfColors.grey400),pw.SizedBox(height:5),pw.Text(tr('توقيع المشتري','Signature acheteur','Buyer signature'),style:pw.TextStyle(font:font,fontSize:10.5,color:PdfColors.grey700))])),
            pw.SizedBox(width:40),
            pw.Expanded(child:pw.Column(children:[pw.Container(height:1,color:PdfColors.grey400),pw.SizedBox(height:5),pw.Text(tr('ختم وتوقيع البائع','Cachet et signature','Seller stamp & signature'),style:pw.TextStyle(font:font,fontSize:10.5,color:PdfColors.grey700))])),
          ]),
          pw.SizedBox(height:16),
          pw.Center(child:pw.Text('SellOra',style:pw.TextStyle(font:bold,fontSize:10,color:PdfColors.grey500))),
        ]),
      ),
    ));
    return doc.save();
  }

  Widget _stepper(int idx){
    final labels=[tr('جديد','Nouveau','New'),tr('تجهيز','Preparation','Preparing'),tr('شحن','Expedition','Shipped'),tr('تسليم','Livre','Delivered')];
    final icons=[Icons.fiber_new,Icons.inventory_2_outlined,Icons.local_shipping_outlined,Icons.check_circle_outline];
    final children=<Widget>[];
    for(var i=0;i<4;i++){
      final done=i<=idx;
      children.add(Column(children:[
        Container(width:38,height:38,decoration:BoxDecoration(color:done?settings.accentColor:Colors.grey.shade200,shape:BoxShape.circle),child:Icon(icons[i],color:done?Colors.white:Colors.grey,size:20)),
        const SizedBox(height:4),
        Text(labels[i],style:TextStyle(fontSize:11.5,fontWeight:done?FontWeight.bold:FontWeight.normal,color:done?Colors.black87:Colors.grey)),
      ]));
      if(i<3) children.add(Expanded(child:Padding(padding:const EdgeInsets.only(bottom:18),child:Divider(thickness:3,color:i<idx?settings.accentColor:Colors.grey.shade300))));
    }
    return Row(crossAxisAlignment:CrossAxisAlignment.start,children:children);
  }

  void _orderDetails(Map<String,dynamic> o){
    showModalBottomSheet(context:ctx,isScrollControlled:true,backgroundColor:const Color(0xFFF4F7F6),shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(24))),builder:(c)=>StatefulBuilder(builder:(c,setS){
      final st=(o['status'] as String?)??'new';
      final items=((o['order_items'] as List?)??[]).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
      final note=(o['note'] as String?)??'';
      final phone=_phoneFromNote(note);
      final closed=st=='cancelled'||st=='returned';
      final idx=['new','preparing','shipped','delivered'].indexOf(st);
      final next={'new':'preparing','preparing':'shipped','shipped':'delivered'}[st];
      final nextLabel={'preparing':tr('بدء التجهيز','Commencer la preparation','Start preparing'),'shipped':tr('تم الشحن','Marquer expediee','Mark as shipped'),'delivered':tr('تم التسليم','Marquer livree','Mark as delivered')}[next]??'';
      final pay={'cod':tr('الدفع عند الاستلام','Paiement a la livraison','Cash on delivery'),'cash':tr('نقدا','Especes','Cash'),'debt':tr('دين على الزبون','Dette client','Customer debt')}[o['payment_method']]??'';
      return SizedBox(height:MediaQuery.of(c).size.height*0.9,child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(18,14,8,6),child:Row(children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${tr('طلب','Commande','Order')} #${_shortId(o)}',style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
            Text(_dtStr(o['created_at'] as String?),style:const TextStyle(color:Colors.grey)),
          ])),
          _pill(_statusTr(st),_statusColor(st)),
          IconButton(icon:const Icon(Icons.close),onPressed:()=>Navigator.pop(c)),
        ])),
        Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(16,4,16,12),children:[
          Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:closed?Row(children:[Icon(_statusIcon(st),color:_statusColor(st)),const SizedBox(width:8),Text(_statusTr(st),style:TextStyle(fontWeight:FontWeight.bold,color:_statusColor(st)))]):_stepper(idx<0?0:idx)),
          const SizedBox(height:12),
          Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(tr('المنتجات','Articles','Items'),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
            const SizedBox(height:8),
            ...items.map((m)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
              Expanded(child:Text('${m['name']}  x${m['qty']}')),
              Text('${_fmt((m['price'] as num).toDouble()*(m['qty'] as num).toInt())} $cur',style:const TextStyle(fontWeight:FontWeight.w600)),
            ]))),
            const Divider(),
            Row(children:[Text(tr('المجموع','Total','Total'),style:const TextStyle(fontWeight:FontWeight.bold)),const Spacer(),Text('${_fmt(_orderTotal(o))} $cur',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:19))]),
            const SizedBox(height:4),
            Text(pay,style:const TextStyle(color:Colors.grey)),
          ])),
          if(note.isNotEmpty) ...[
            const SizedBox(height:12),
            Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(tr('بيانات التوصيل','Livraison','Delivery'),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
              const SizedBox(height:6),
              Text('📍 $note'),
              if(phone.isNotEmpty) ...[
                const SizedBox(height:10),
                Row(children:[
                  _actBtn(Icons.call_outlined,tr('اتصال','Appeler','Call'),()=>_open('tel:$phone')),
                  const SizedBox(width:8),
                  _actBtn(Icons.chat_outlined,'WhatsApp',()=>_open('https://wa.me/${_intlPhone(phone)}')),
                ]),
              ],
            ])),
          ],
        ])),
        SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(16,6,16,12),child:Column(mainAxisSize:MainAxisSize.min,children:[
          if(next!=null) SizedBox(width:double.infinity,height:50,child:ElevatedButton(onPressed:() async { await _setOrderStatus(o,next); setS((){}); },style:ElevatedButton.styleFrom(backgroundColor:settings.accentColor),child:Text(nextLabel))),
          const SizedBox(height:8),
          Row(children:[
            _actBtn(Icons.print_outlined,tr('فاتورة PDF','Facture PDF','PDF invoice'),()=>_printInvoice(o)),
            const SizedBox(width:8),
            _actBtn(Icons.share_outlined,tr('واتساب','WhatsApp','WhatsApp'),()=>_open('https://wa.me/?text=${Uri.encodeComponent(_invoiceText(o))}')),
            if(!closed) ...[const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:() async { if(await _confirmAsk(tr('إلغاء هذا الطلب وإرجاع المخزون؟','Annuler et remettre en stock ?','Cancel this order and restock?'))){ await _setOrderStatus(o,'cancelled'); setS((){}); } },icon:const Icon(Icons.cancel_outlined,color:Color(0xFFE53935)),label:Text(tr('إلغاء','Annuler','Cancel'),style:const TextStyle(color:Color(0xFFE53935)))))],
            if(st=='delivered') ...[const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:() async { if(await _confirmAsk(tr('تسجيل مرتجع وإرجاع المخزون؟','Enregistrer un retour ?','Record a return and restock?'))){ await _setOrderStatus(o,'returned'); setS((){}); } },icon:const Icon(Icons.undo,color:Color(0xFFEF6C00)),label:Text(tr('مرتجع','Retour','Return'),style:const TextStyle(color:Color(0xFFEF6C00)))))],
          ]),
        ]))),
      ]));
    }));
  }

  Widget _actBtn(IconData ic,String label,VoidCallback onTap)=>Expanded(child:OutlinedButton.icon(onPressed:onTap,icon:Icon(ic,size:18),label:Text(label,maxLines:1,overflow:TextOverflow.ellipsis)));

  // ----- الزبناء -----
  Widget _customerCard(Customer c){
    final hasDebt=c.debt>0; final col=hasDebt?const Color(0xFFE53935):const Color(0xFF00897B);
    return Card(margin:const EdgeInsets.only(bottom:10),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        CircleAvatar(backgroundColor:col.withOpacity(0.12),backgroundImage:c.photo.isEmpty?null:MemoryImage(base64Decode(c.photo)),child:c.photo.isEmpty?Text(c.name.isEmpty?'?':c.name.substring(0,1).toUpperCase(),style:TextStyle(fontWeight:FontWeight.bold,color:col)):null),
        const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(c.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:15.5)),
          if(c.phone.isNotEmpty) Text(c.phone,style:const TextStyle(color:Colors.grey,fontSize:12.5)),
          if(c.address.isNotEmpty) Text(c.address,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.grey,fontSize:12.5)),
        ])),
        hasDebt?_pill('${_fmt(c.debt)} $cur',const Color(0xFFE53935)):_pill(tr('بلا دين','Aucune dette','No debt'),const Color(0xFF2E7D32)),
        PopupMenuButton<String>(onSelected:(v){ if(v=='edit'){ _customerSheet(c); } else { _deleteCustomer(c); } },itemBuilder:(x)=>[
          PopupMenuItem<String>(value:'edit',child:Text(tr('تعديل','Modifier','Edit'))),
          PopupMenuItem<String>(value:'del',child:Text(tr('حذف','Supprimer','Delete'),style:const TextStyle(color:Color(0xFFE53935)))),
        ]),
      ]),
      if(c.phone.isNotEmpty||hasDebt) const SizedBox(height:8),
      if(c.phone.isNotEmpty||hasDebt) Row(children:[
        if(c.phone.isNotEmpty) _actBtn(Icons.call_outlined,tr('اتصال','Appeler','Call'),()=>_open('tel:${c.phone}')),
        if(hasDebt&&c.phone.isNotEmpty) ...[const SizedBox(width:8),_actBtn(Icons.chat_outlined,tr('تذكير','Rappel','Remind'),()=>openWhats(c))],
        if(hasDebt) ...[const SizedBox(width:8),_actBtn(Icons.payments_outlined,tr('سداد','Payer','Pay'),()=>_customerPaySheet(c))],
      ]),
    ])));
  }

  Widget _customersSection(){
    final q=customerCtl.text.trim().toLowerCase();
    final list=customers.where((c)=>q.isEmpty||c.name.toLowerCase().contains(q)||c.phone.contains(q)).toList();
    final debtors=customers.where((c)=>c.debt>0).length;
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(12,10,12,6),child:Row(children:[
        Expanded(child:TextField(controller:customerCtl,onChanged:(_)=>setState((){}),decoration:InputDecoration(hintText:tr('ابحث بالاسم أو الهاتف...','Rechercher...','Search by name or phone...'),prefixIcon:const Icon(Icons.search),isDense:true,contentPadding:const EdgeInsets.symmetric(vertical:12)))),
        const SizedBox(width:8),
        SizedBox(height:48,child:ElevatedButton.icon(onPressed:()=>_customerSheet(null),icon:const Icon(Icons.person_add_alt_1),label:Text(tr('جديد','Nouveau','New')))),
      ])),
      Container(margin:const EdgeInsets.fromLTRB(12,2,12,8),padding:const EdgeInsets.symmetric(vertical:12),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Row(children:[
        _miniStatText(tr('الزبناء','Clients','Customers'),'${customers.length}',const Color(0xFF00897B)),
        _miniStatText(tr('عليهم ديون','Debiteurs','Debtors'),'$debtors',const Color(0xFFEF6C00)),
        _miniStat(tr('إجمالي الديون','Total dettes','Total debts'),totalDebt.toDouble(),const Color(0xFFE53935)),
      ])),
      Expanded(child:list.isEmpty?Center(child:Text(tr('لا يوجد زبناء','Aucun client','No customers'))):ListView.builder(padding:const EdgeInsets.fromLTRB(12,4,12,16),itemCount:list.length,itemBuilder:(c,i)=>_customerCard(list[i]))),
    ]);
  }

  void _customerSheet(Customer? c){
    final nameC=TextEditingController(text:c?.name??''), phoneC=TextEditingController(text:c?.phone??''), addrC=TextEditingController(text:c?.address??''); var photo=c?.photo??'';
    showModalBottomSheet(context:ctx,isScrollControlled:true,backgroundColor:const Color(0xFFF4F7F6),shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(24))),builder:(b)=>StatefulBuilder(builder:(b,setS)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(b).viewInsets.bottom+18),child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(c==null?tr('زبون جديد','Nouveau client','New customer'):tr('تعديل الزبون','Modifier le client','Edit customer'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
      const SizedBox(height:14),
      Center(child:Column(children:[CircleAvatar(radius:36,backgroundImage:photo.isEmpty?null:MemoryImage(base64Decode(photo)),child:photo.isEmpty?const Icon(Icons.person,size:36):null),TextButton.icon(onPressed:() async { final f=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:600,maxHeight:600,imageQuality:70); if(f!=null){ final b=await f.readAsBytes(); setS(()=>photo=base64Encode(b)); } },icon:const Icon(Icons.photo_camera_outlined),label:Text(tr('صورة الزبون','Photo du client','Customer photo')))])),
      TextField(controller:nameC,decoration:InputDecoration(labelText:tr('الاسم *','Nom *','Name *'),prefixIcon:const Icon(Icons.person_outline))),
      const SizedBox(height:10),
      TextField(controller:phoneC,keyboardType:TextInputType.phone,decoration:InputDecoration(labelText:tr('الهاتف','Telephone','Phone'),prefixIcon:const Icon(Icons.phone_outlined))),
      const SizedBox(height:10),
      TextField(controller:addrC,decoration:InputDecoration(labelText:tr('العنوان','Adresse','Address'),prefixIcon:const Icon(Icons.location_on_outlined))),
      const SizedBox(height:16),
      SizedBox(height:50,child:ElevatedButton(onPressed:(){ if(nameC.text.trim().isEmpty){ toast(tr('أدخل اسم الزبون','Entrez le nom','Enter the name')); return; } Navigator.pop(b); _saveCustomer(c,nameC.text.trim(),phoneC.text.trim(),addrC.text.trim(),photo); },child:Text(tr('حفظ','Enregistrer','Save')))),
    ])))));
  }

  Future<void> _saveCustomer(Customer? c,String name,String phone,String address,[String photo='']) async {
    try{
      Map<String,dynamic> row;
      if(c==null){ row=Map<String,dynamic>.from(await sb.from('customers').insert({'name':name,'phone':phone,'address':address}).select().single()); }
      else { row=Map<String,dynamic>.from(await sb.from('customers').update({'name':name,'phone':phone,'address':address}).eq('id',c.id).select().single()); }
      final nc=Customer.fromDb(row); nc.photo=photo; final _pp=await SharedPreferences.getInstance(); if(photo.isEmpty){ await _pp.remove('cust_photo_'+nc.id); } else { await _pp.setString('cust_photo_'+nc.id,photo); }
      setState((){ final i=customers.indexWhere((x)=>x.id==nc.id); if(i>=0){ customers[i]=nc; } else { customers.add(nc); } });
      toast(tr('تم حفظ الزبون','Client enregistre','Customer saved'));
    }catch(e){ _err(e); }
  }

  void _customerPaySheet(Customer c){
    final amtC=TextEditingController(text:_fmt(c.debt));
    showModalBottomSheet(context:ctx,isScrollControlled:true,backgroundColor:const Color(0xFFF4F7F6),shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(24))),builder:(b)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(b).viewInsets.bottom+18),child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('${tr('سداد دين','Paiement dette','Pay debt')} - ${c.name}',style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
      const SizedBox(height:4),
      Text('${tr('الدين الحالي:','Dette actuelle:','Current debt:')} ${_fmt(c.debt)} $cur',style:const TextStyle(color:Colors.grey)),
      const SizedBox(height:14),
      TextField(controller:amtC,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:tr('مبلغ السداد','Montant','Payment amount'),prefixIcon:const Icon(Icons.payments_outlined),suffixText:cur)),
      const SizedBox(height:16),
      SizedBox(height:50,child:ElevatedButton(onPressed:(){ final v=double.tryParse(amtC.text.replaceAll(',','.'))??0; if(v<=0){ toast(tr('أدخل مبلغا صحيحا','Montant invalide','Enter a valid amount')); return; } Navigator.pop(b); _payDebtDb(c,v); },child:Text(tr('تأكيد السداد','Confirmer','Confirm payment')))),
    ]))));
  }

  Future<void> _deleteCustomer(Customer c) async {
    if(!await _confirmAsk('${tr('حذف الزبون','Supprimer le client','Delete customer')} ${c.name}؟')) return;
    try{ await sb.from('customers').delete().eq('id',c.id); setState(()=>customers.removeWhere((x)=>x.id==c.id)); }catch(e){ _err(e); }
  }

  // ----- المحاسبة -----
  bool _inPeriod(Tx x){
    if(txPeriod=='all') return true;
    final d=DateTime.tryParse(x.date); if(d==null) return false;
    final now=DateTime.now(); final today=DateTime(now.year,now.month,now.day); final day=DateTime(d.year,d.month,d.day);
    if(txPeriod=='today') return day==today;
    if(txPeriod=='week') return !day.isBefore(today.subtract(const Duration(days:6)));
    return d.year==now.year&&d.month==now.month;
  }

  Widget _txTile(Tx x){
    final isInc=x.type=='income'; final col=isInc?const Color(0xFF2E7D32):const Color(0xFFE53935);
    return Container(margin:const EdgeInsets.only(bottom:8),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),child:ListTile(
      leading:CircleAvatar(backgroundColor:col.withOpacity(0.12),child:Icon(isInc?Icons.south_west:Icons.north_east,color:col,size:20)),
      title:Text(txDesc(x),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w600)),
      subtitle:Text('${catTr(x.cat)} • ${x.date}'),
      trailing:Row(mainAxisSize:MainAxisSize.min,children:[
        Text('${isInc?'+':'-'}${_fmt(x.amount)}',style:TextStyle(color:col,fontWeight:FontWeight.w800,fontSize:15.5)),
        if(isAdmin) PopupMenuButton<String>(onSelected:(v){ _deleteTx(x); },itemBuilder:(c)=>[PopupMenuItem<String>(value:'del',child:Text(tr('حذف','Supprimer','Delete'),style:const TextStyle(color:Color(0xFFE53935))))]),
      ]),
    ));
  }

  Future<void> _deleteTx(Tx x) async {
    if(!await _confirmAsk(tr('حذف هذه العملية المالية؟','Supprimer cette operation ?','Delete this transaction?'))) return;
    try{ await sb.from('transactions').delete().eq('id',x.id); setState(()=>txs.removeWhere((y)=>y.id==x.id)); }catch(e){ _err(e); }
  }

  Widget _accountingSection(){
    final list=txs.where(_inPeriod).toList();
    final inc=list.where((x)=>x.type=='income').fold<double>(0,(a,x)=>a+x.amount);
    final exp=list.where((x)=>x.type=='expense').fold<double>(0,(a,x)=>a+x.amount);
    Widget chip(String k,String label)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(label),selected:txPeriod==k,onSelected:(_)=>setState(()=>txPeriod=k)));
    return Stack(children:[
      ListView(padding:const EdgeInsets.fromLTRB(12,10,12,90),children:[
        SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[chip('today',tr('اليوم','Aujourd hui','Today')),chip('week',tr('7 أيام','7 jours','7 days')),chip('month',tr('هذا الشهر','Ce mois','This month')),chip('all',tr('الكل','Tout','All'))])),
        const SizedBox(height:10),
        Container(padding:const EdgeInsets.symmetric(vertical:14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Row(children:[
          _miniStat(tr('المداخيل','Revenus','Income'),inc,const Color(0xFF2E7D32)),
          _miniStat(tr('المصاريف','Depenses','Expenses'),exp,const Color(0xFFE53935)),
          _miniStat(tr('الربح','Benefice','Profit'),inc-exp,inc-exp>=0?const Color(0xFF1565C0):const Color(0xFFE53935)),
        ])),
        const SizedBox(height:12),
        if(list.isEmpty) Padding(padding:const EdgeInsets.all(30),child:Center(child:Text(tr('لا توجد عمليات في هذه الفترة','Aucune operation sur cette periode','No transactions in this period')))),
        ...list.map(_txTile),
      ]),
      Positioned(bottom:14,left:14,right:14,child:SizedBox(height:52,child:ElevatedButton.icon(onPressed:_txSheet,icon:const Icon(Icons.add),label:Text(tr('إضافة مدخول / مصروف','Ajouter revenu / depense','Add income / expense'))))),
    ]);
  }

  Widget _typeBtn(String l,IconData ic,Color c,bool sel,VoidCallback onTap)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(14),child:Container(padding:const EdgeInsets.symmetric(vertical:14),decoration:BoxDecoration(color:sel?c:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:sel?c:Colors.grey.shade300)),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(ic,color:sel?Colors.white:c),const SizedBox(width:6),Text(l,style:TextStyle(fontWeight:FontWeight.bold,color:sel?Colors.white:Colors.black87))])));

  void _txSheet(){
    var isIncome=true; var cat='';
    final amtC=TextEditingController(), descC=TextEditingController();
    final incCats=<List<String>>[['مبيعات','Ventes','Sales'],['خدمات','Services','Services'],['أخرى','Autre','Other']];
    final expCats=<List<String>>[['شراء بضاعة','Achat marchandise','Goods purchase'],['إيجار','Loyer','Rent'],['رواتب','Salaires','Salaries'],['فواتير','Factures','Bills'],['نقل','Transport','Transport'],['أخرى','Autre','Other']];
    showModalBottomSheet(context:ctx,isScrollControlled:true,backgroundColor:const Color(0xFFF4F7F6),shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(24))),builder:(b)=>StatefulBuilder(builder:(b,setS){
      final cats=isIncome?incCats:expCats;
      if(!cats.any((e)=>e[0]==cat)) cat=cats.first[0];
      return Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(b).viewInsets.bottom+18),child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(tr('عملية مالية جديدة','Nouvelle operation','New transaction'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
        const SizedBox(height:12),
        Row(children:[
          Expanded(child:_typeBtn(tr('مدخول','Revenu','Income'),Icons.south_west,const Color(0xFF2E7D32),isIncome,(){ setS(()=>isIncome=true); })),
          const SizedBox(width:10),
          Expanded(child:_typeBtn(tr('مصروف','Depense','Expense'),Icons.north_east,const Color(0xFFE53935),!isIncome,(){ setS(()=>isIncome=false); })),
        ]),
        const SizedBox(height:12),
        TextField(controller:amtC,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:tr('المبلغ *','Montant *','Amount *'),prefixIcon:const Icon(Icons.payments_outlined),suffixText:cur)),
        const SizedBox(height:10),
        Wrap(spacing:8,runSpacing:6,children:cats.map((e)=>ChoiceChip(label:Text(lang==0?e[0]:(lang==1?e[1]:e[2])),selected:cat==e[0],onSelected:(_)=>setS(()=>cat=e[0]))).toList()),
        const SizedBox(height:10),
        TextField(controller:descC,decoration:InputDecoration(labelText:tr('الوصف (اختياري)','Description (optionnel)','Description (optional)'),prefixIcon:const Icon(Icons.notes))),
        const SizedBox(height:16),
        SizedBox(height:50,child:ElevatedButton(onPressed:(){ final v=double.tryParse(amtC.text.replaceAll(',','.'))??0; if(v<=0){ toast(tr('أدخل مبلغا صحيحا','Montant invalide','Enter a valid amount')); return; } Navigator.pop(b); _insertTx(isIncome?'income':'expense',descC.text.trim(),amtC.text.replaceAll(',','.'),cat); },child:Text(tr('حفظ','Enregistrer','Save')))),
      ])));
    }));
  }

  // ----- إعدادات المتجر / المظهر / الأصناف -----
  Widget _hintSaved()=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xFFE8F5E9),borderRadius:BorderRadius.circular(12)),child:Row(children:[const Icon(Icons.cloud_done_outlined,color:Color(0xFF2E7D32),size:20),const SizedBox(width:8),Expanded(child:Text(tr('تُحفظ التغييرات تلقائيا وتظهر لكل الزبائن','Enregistrement automatique pour tous les clients','Changes save automatically and apply to all customers'),style:const TextStyle(fontSize:12.5,color:Color(0xFF1B5E20))))]));

  Widget _sf(String label,String init,void Function(String) setter,{IconData? icon,TextInputType? kb,TextDirection? dir})=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(initialValue:init,keyboardType:kb,textDirection:dir,decoration:InputDecoration(labelText:label,prefixIcon:icon==null?null:Icon(icon),filled:true,fillColor:const Color(0xFFF4F7F6)),onChanged:(v){ setter(v); _save(); }));

  Widget _storeSettingsSection()=>ListView(padding:const EdgeInsets.fromLTRB(12,10,12,24),children:[
    _hintSaved(),
    _panel(tr('هوية المتجر','Identite','Store identity'),Icons.storefront_outlined,[
      _sf(tr('اسم المتجر بالعربية','Nom (arabe)','Store name (Arabic)'),settings.storeAr,(v)=>settings.storeAr=v,icon:Icons.badge_outlined),
      _sf(tr('اسم المتجر بالفرنسية','Nom (francais)','Store name (French)'),settings.storeFr,(v)=>settings.storeFr=v,icon:Icons.badge_outlined),
      _sf(tr('اسم المتجر بالإنجليزية','Nom (anglais)','Store name (English)'),settings.storeEn,(v)=>settings.storeEn=v,icon:Icons.badge_outlined,dir:TextDirection.ltr),
      _sf(tr('العملة','Devise','Currency'),settings.currency,(v)=>settings.currency=v,icon:Icons.attach_money),
    ]),
    _panel(tr('معلومات التواصل','Contact','Contact info'),Icons.call_outlined,[
      _sf(tr('الهاتف','Telephone','Phone'),settings.phone,(v)=>settings.phone=v,icon:Icons.phone_outlined,kb:TextInputType.phone,dir:TextDirection.ltr),
      _sf('WhatsApp',settings.whatsapp,(v)=>settings.whatsapp=v,icon:Icons.chat_outlined,kb:TextInputType.phone,dir:TextDirection.ltr),
      _sf('Gmail',settings.gmail,(v)=>settings.gmail=v,icon:Icons.mail_outline,kb:TextInputType.emailAddress,dir:TextDirection.ltr),
      _sf(tr('العنوان','Adresse','Address'),settings.address,(v)=>settings.address=v,icon:Icons.location_on_outlined),
      _sf(tr('ساعات العمل','Horaires','Opening hours'),settings.hours,(v)=>settings.hours=v,icon:Icons.schedule),
    ]),
    _panel(tr('الشبكات الاجتماعية','Reseaux sociaux','Social links'),Icons.public,[
      _sf('Facebook',settings.facebook,(v)=>settings.facebook=v,icon:Icons.facebook,dir:TextDirection.ltr),
      _sf('TikTok',settings.tiktok,(v)=>settings.tiktok=v,icon:Icons.music_note,dir:TextDirection.ltr),
      _sf('Instagram',settings.instagram,(v)=>settings.instagram=v,icon:Icons.camera_alt_outlined,dir:TextDirection.ltr),
      _sf('YouTube',settings.youtube,(v)=>settings.youtube=v,icon:Icons.play_circle_outline,dir:TextDirection.ltr),
      _sf('Telegram',settings.telegram,(v)=>settings.telegram=v,icon:Icons.send_outlined,dir:TextDirection.ltr),
      _sf(tr('الموقع الإلكتروني','Site web','Website'),settings.website,(v)=>settings.website=v,icon:Icons.language,dir:TextDirection.ltr),
      OutlinedButton.icon(onPressed:()=>shareCampaign(null),icon:const Icon(Icons.campaign_outlined),label:Text(tr('إطلاق حملة المتجر','Lancer la campagne','Launch store campaign'))),
    ]),
    _panel(tr('رسالة تذكير الدين','Message de rappel','Debt reminder message'),Icons.sms_outlined,[
      _sf(tr('بالعربية','Arabe','Arabic'),settings.reminderAr,(v)=>settings.reminderAr=v,icon:Icons.sms_outlined),
      _sf(tr('بالفرنسية','Francais','French'),settings.reminderFr,(v)=>settings.reminderFr=v,icon:Icons.sms_outlined),
      _sf(tr('بالإنجليزية','Anglais','English'),settings.reminderEn,(v)=>settings.reminderEn=v,icon:Icons.sms_outlined,dir:TextDirection.ltr),
    ]),
  ]);

  Widget _colorBlock(String label,Color current,void Function(Color) onPick,{bool light=false})=>Padding(padding:const EdgeInsets.only(bottom:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(label,style:const TextStyle(fontWeight:FontWeight.w700)),
    _swatches(current,(c){ onPick(c); },light:light),
  ]));

  Widget _appearanceSection()=>ListView(padding:const EdgeInsets.fromLTRB(12,10,12,24),children:[
    _hintSaved(),
    _panel(tr('معاينة مباشرة','Apercu en direct','Live preview'),Icons.visibility_outlined,[
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:settings.bgColor,borderRadius:BorderRadius.circular(14),border:Border.all(color:Colors.grey.shade200)),child:Row(children:[
        settings.logoPhoto.isEmpty?Text(settings.logoEmoji,style:const TextStyle(fontSize:30)):CircleAvatar(radius:20,backgroundImage:MemoryImage(base64Decode(settings.logoPhoto))),
        const SizedBox(width:8),
        Expanded(child:Text(lang==0?settings.storeAr:(lang==1?settings.storeFr:settings.storeEn),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontWeight:FontWeight.w900,fontSize:settings.fontSize+4,color:settings.accentColor))),
        Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:8),decoration:BoxDecoration(color:settings.mainColor,borderRadius:BorderRadius.circular(20)),child:Text(tr('زر','Bouton','Button'),style:TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:settings.fontSize))),
      ])),
    ]),
    _panel(tr('الألوان','Couleurs','Colors'),Icons.palette_outlined,[
      _colorBlock(tr('اللون الرئيسي','Couleur principale','Main color'),settings.mainColor,(c){ setState(()=>settings.mainColor=c); _save(); }),
      _colorBlock(tr('لون الأسعار والأزرار','Couleur accent','Accent color'),settings.accentColor,(c){ setState(()=>settings.accentColor=c); _save(); }),
      _colorBlock(tr('لون الخلفية','Fond','Background'),settings.bgColor,(c){ setState(()=>settings.bgColor=c); _save(); },light:true),
      _colorBlock(tr('لون الخط','Couleur du texte','Text color'),settings.textColor,(c){ setState(()=>settings.textColor=c); _save(); }),
    ]),
    _panel(tr('الخط والشعار','Texte et logo','Font and logo'),Icons.text_fields,[
      Row(children:[Text(tr('حجم الخط','Taille texte','Font size'),style:const TextStyle(fontWeight:FontWeight.w700)),Expanded(child:Slider(value:settings.fontSize,min:13,max:22,divisions:9,label:settings.fontSize.round().toString(),onChanged:(v){ setState(()=>settings.fontSize=v); _save(); }))]),
      Text(tr('شعار التطبيق','Logo','App logo'),style:const TextStyle(fontWeight:FontWeight.w700)),
      const SizedBox(height:6),
      Wrap(spacing:8,runSpacing:6,children:['📚','📖','🎓','✏️','🛒','🏪','⭐','💡','🎁','🛍️','🧸','🎨'].map((e)=>ChoiceChip(label:Text(e,style:const TextStyle(fontSize:22)),selected:settings.logoEmoji==e,onSelected:(_){ setState(()=>settings.logoEmoji=e); _save(); })).toList()),
          const SizedBox(height:10),
          Row(children:[
            if(settings.logoPhoto.isNotEmpty) CircleAvatar(radius:26,backgroundImage:MemoryImage(base64Decode(settings.logoPhoto))),
            const SizedBox(width:10),
            Expanded(child:OutlinedButton.icon(onPressed:() async { final f=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:600,maxHeight:600,imageQuality:75); if(f!=null){ final b=await f.readAsBytes(); setState(()=>settings.logoPhoto=base64Encode(b)); _save(); } },icon:const Icon(Icons.photo_camera_outlined),label:Text(tr('صورة / شعار المتجر','Photo de la boutique','Store photo / logo')))),
            if(settings.logoPhoto.isNotEmpty) IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){ setState(()=>settings.logoPhoto=''); _save(); }),
          ]),
          const SizedBox(height:12),
          Text(tr('خلفية المتجر (الغلاف)','Couverture de la boutique','Store cover background'),style:const TextStyle(fontWeight:FontWeight.w700)),
          const SizedBox(height:6),
          if(settings.coverPhoto.isNotEmpty) ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.memory(base64Decode(settings.coverPhoto),height:110,width:double.infinity,fit:BoxFit.cover)),
          const SizedBox(height:8),
          Row(children:[
            Expanded(child:OutlinedButton.icon(onPressed:() async { final f=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:1400,maxHeight:800,imageQuality:78); if(f!=null){ final b=await f.readAsBytes(); setState(()=>settings.coverPhoto=base64Encode(b)); _save(); } },icon:const Icon(Icons.wallpaper_outlined),label:Text(tr('اختيار صورة الخلفية','Choisir la couverture','Choose cover image')))),
            if(settings.coverPhoto.isNotEmpty) IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){ setState(()=>settings.coverPhoto=''); _save(); }),
          ]),
    ]),
  ]);

  Widget _categoriesSection(){
    return Stack(children:[
      ListView(padding:const EdgeInsets.fromLTRB(12,10,12,90),children:[
        _hintSaved(),
        ...settings.categories.asMap().entries.map((e){
          final name=e.value; final n=products.where((p)=>p.cat==name).length;
          return Container(margin:const EdgeInsets.only(bottom:10),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:ListTile(
            leading:Container(width:46,height:46,alignment:Alignment.center,decoration:BoxDecoration(color:catColor(name).withOpacity(0.12),shape:BoxShape.circle),child:Text(settings.catIcons[name]??'🛍️',style:const TextStyle(fontSize:24))),
            title:Text(catTr(name),style:const TextStyle(fontWeight:FontWeight.bold)),
            subtitle:Text('$n ${tr('منتج','produit(s)','product(s)')}'),
            trailing:const Icon(Icons.edit_outlined),
            onTap:()=>_categorySheet(e.key),
          ));
        }),
      ]),
      Positioned(bottom:14,left:14,right:14,child:SizedBox(height:52,child:ElevatedButton.icon(onPressed:()=>_categorySheet(null),icon:const Icon(Icons.add),label:Text(tr('إضافة صنف جديد','Ajouter une categorie','Add new category'))))),
    ]);
  }

  void _categorySheet(int? index){
    final old=index==null?'':settings.categories[index];
    final nameC=TextEditingController(text:old);
    var emoji=index==null?'🛍️':(settings.catIcons[old]??'🛍️');
    final emojis=['📚','📖','✏️','🎒','🖊️','📎','🎨','🧮','💻','📱','🎧','🔌','🔋','🖨️','🗂️','📓','🧸','🎁','🛒','👕','👟','🍎','☕','🏠'];
    showModalBottomSheet(context:ctx,isScrollControlled:true,backgroundColor:const Color(0xFFF4F7F6),shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(24))),builder:(b)=>StatefulBuilder(builder:(b,setS)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(b).viewInsets.bottom+18),child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(index==null?tr('صنف جديد','Nouvelle categorie','New category'):tr('تعديل الصنف','Modifier la categorie','Edit category'),style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
      const SizedBox(height:12),
      TextField(controller:nameC,decoration:InputDecoration(labelText:tr('اسم الصنف *','Nom *','Name *'),prefixIcon:const Icon(Icons.label_outline))),
      const SizedBox(height:12),
      Text(tr('الأيقونة','Icone','Icon'),style:const TextStyle(fontWeight:FontWeight.bold)),
      const SizedBox(height:6),
      Wrap(spacing:8,runSpacing:8,children:emojis.map((e)=>InkWell(onTap:()=>setS(()=>emoji=e),borderRadius:BorderRadius.circular(12),child:Container(width:46,height:46,alignment:Alignment.center,decoration:BoxDecoration(color:emoji==e?settings.accentColor.withOpacity(0.18):Colors.white,borderRadius:BorderRadius.circular(12),border:Border.all(color:emoji==e?settings.accentColor:Colors.transparent,width:2)),child:Text(e,style:const TextStyle(fontSize:24))))).toList()),
      const SizedBox(height:16),
      SizedBox(height:50,child:ElevatedButton(onPressed:(){
        final nm=nameC.text.trim();
        if(nm.isEmpty){ toast(tr('أدخل اسم الصنف','Entrez le nom','Enter the name')); return; }
        if(index==null){
          if(settings.categories.contains(nm)){ toast(tr('هذا الصنف موجود','Existe deja','Already exists')); return; }
          setState((){ settings.categories.add(nm); settings.catIcons[nm]=emoji; });
          _save();
        } else {
          if(nm!=old){ renameCat(index,nm); }
          setState(()=>settings.catIcons[nm]=emoji);
          _save();
        }
        Navigator.pop(b);
      },child:Text(tr('حفظ','Enregistrer','Save')))),
      if(index!=null) TextButton(onPressed:(){
        final n=products.where((p)=>p.cat==old).length;
        if(n>0){ toast(tr('انقل منتجات هذا الصنف أولا','Deplacez d abord ses produits','Move its products first')); return; }
        Navigator.pop(b); deleteCat(index);
      },child:Text(tr('حذف الصنف','Supprimer la categorie','Delete category'),style:const TextStyle(color:Color(0xFFE53935)))),
    ])))));
  }

  // ===================== الطلبات (للمدير) =====================
  final _statuses=['new','preparing','shipped','delivered','returned','cancelled'];
  String _statusTr(String s)=>{'new':tr('جديد','Nouveau','New'),'preparing':tr('قيد التجهيز','En preparation','Preparing'),'shipped':tr('شُحن','Expedie','Shipped'),'delivered':tr('تم التسليم','Livre','Delivered'),'returned':tr('مرتجع','Retourne','Returned'),'cancelled':tr('ملغى','Annule','Cancelled')}[s]??s;
  String _dtStr(String? s){
    final d=DateTime.tryParse(s??'')?.toLocal(); if(d==null) return '';
    String two(int n)=>n.toString().padLeft(2,'0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }
  String _shortId(Map<String,dynamic> o){ final s=(o['id']??'').toString().replaceAll('-',''); return (s.length>=6?s.substring(0,6):s).toUpperCase(); }

  Widget _orderTile(Map<String,dynamic> o){
    final items=((o['order_items'] as List?)??[]).map((i)=>'${i['name']} x${i['qty']}').join(' ، ');
    final st=(o['status'] as String?)??'new';
    final pay={'cod':tr('عند الاستلام','A la livraison','Cash on delivery'),'cash':tr('نقدا','Especes','Cash'),'debt':tr('دين','Dette','Debt')}[o['payment_method']]??'';
    final note=(o['note'] as String?)??'';
    final col=_statusColor(st);
    return Card(margin:const EdgeInsets.only(bottom:10),clipBehavior:Clip.antiAlias,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:InkWell(onTap:()=>_orderDetails(o),child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:col.withOpacity(0.12),shape:BoxShape.circle),child:Icon(_statusIcon(st),color:col,size:22)),
        const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('#${_shortId(o)} • ${_fmt(_orderTotal(o))} $cur',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
          Text('${_dtStr(o['created_at'] as String?)} • $pay',style:const TextStyle(color:Colors.grey,fontSize:12.5)),
        ])),
        _pill(_statusTr(st),col),
        const Icon(Icons.chevron_right,color:Colors.grey),
      ]),
      if(items.isNotEmpty) Padding(padding:const EdgeInsets.only(top:8),child:Text('🛒 $items',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13.5))),
      if(note.isNotEmpty) Padding(padding:const EdgeInsets.only(top:4),child:Text('📍 $note',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,color:Colors.black54))),
    ]))));
  }
  Future<void> _setOrderStatus(Map<String,dynamic> o,String s) async {
    try{ await sb.from('orders').update({'status':s}).eq('id',o['id']); setState(()=>o['status']=s); _refresh(); toast(tr('تم تحديث حالة الطلب','Statut mis a jour','Order status updated')); }catch(e){ _err(e); }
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
  final _name=TextEditingController(), _phone=TextEditingController(), _email=TextEditingController(), _pass=TextEditingController(), _pass2=TextEditingController(), _code=TextEditingController();
  bool signup=false, hide=true, busy=false, recovery=false;
  String? error, info;
  String t(String ar,String fr,[String? en])=>widget.tr(ar,fr,en);

  @override void dispose(){ _name.dispose(); _phone.dispose(); _email.dispose(); _pass.dispose(); _pass2.dispose(); _code.dispose(); super.dispose(); }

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

  Future<void> _forgot() async {
    final ok=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>ForgotPasswordPage(tr:widget.tr,errText:widget.errText,lang:widget.lang,mainColor:widget.mainColor,initialEmail:_email.text.trim())));
    if(ok==true && mounted) Navigator.pop(context,true);
  }
  void _switch(bool toSignup)=>setState((){ signup=toSignup; error=null; info=null; });

  @override Widget build(BuildContext context){
    final pink=widget.mainColor;
    Widget label(String s)=>Padding(padding:const EdgeInsets.only(bottom:8,top:18),child:Text(s,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600,color:Color(0xFF1A1A1A))));
    InputDecoration deco(String hint,{Widget? suffix})=>InputDecoration(hintText:hint,hintStyle:const TextStyle(color:Color(0xFF9E9E9E),fontSize:16),suffixIcon:suffix,filled:true,fillColor:Colors.white,contentPadding:const EdgeInsets.symmetric(vertical:16,horizontal:16),border:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:const BorderSide(color:Color(0xFFE0E0E0))),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:const BorderSide(color:Color(0xFFE0E0E0))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide(color:pink,width:1.6)),errorBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:const BorderSide(color:Color(0xFFE53935))));
    Widget social(String name,Widget icon)=>SizedBox(height:54,child:OutlinedButton(onPressed:busy?null:()=>setState(()=>info=t('الدخول عبر $name سيُفعّل قريبا، استعمل البريد وكلمة السر حاليا','Connexion $name bientot disponible','Sign in with $name coming soon, use email and password for now')),style:OutlinedButton.styleFrom(foregroundColor:Colors.black,side:const BorderSide(color:Color(0xFFE0E0E0)),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[icon,const SizedBox(width:10),Text(name,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w600))])));
    return Directionality(
      textDirection:widget.lang==0?TextDirection.rtl:TextDirection.ltr,
      child:Scaffold(
        backgroundColor:Colors.white,
        body:SafeArea(child:SingleChildScrollView(
          padding:const EdgeInsets.fromLTRB(22,18,22,18),
          child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Form(key:_formKey,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Row(children:[
              Text(widget.logo,style:const TextStyle(fontSize:34)),
              const SizedBox(width:8),
              Expanded(child:RichText(text:TextSpan(style:const TextStyle(fontSize:36,fontWeight:FontWeight.w900,letterSpacing:-1.2),children:[const TextSpan(text:'Sell',style:TextStyle(color:Color(0xFF1A1A2E))),TextSpan(text:'Ora',style:TextStyle(color:pink))]))),
              IconButton(icon:const Icon(Icons.storefront_outlined,color:Color(0xFF616161)),tooltip:t('تصفّح كزائر','Parcourir comme invite','Browse as guest'),onPressed:busy?null:()=>Navigator.pop(context,false)),
            ]),
            const SizedBox(height:34),
            Text(signup?t('أنشئ حسابك','Creez votre compte','Create your account'):t('سجّل الدخول إلى حسابك','Connectez-vous a votre compte','Log in to your account'),style:const TextStyle(fontSize:30,fontWeight:FontWeight.w700,color:Color(0xFF1A1A1A))),
            const SizedBox(height:8),
            Text(signup?t('ابدأ متجرك في دقائق','Lancez votre boutique en quelques minutes','Start your store in minutes'):t('استعمل بريدك وكلمة السر','Utilisez votre email et mot de passe','Use your email and password'),style:const TextStyle(fontSize:16,color:Color(0xFF616161))),
            const SizedBox(height:10),
            if(error!=null) _banner(error!,true),
            if(info!=null) _banner(info!,false),
            if(signup) ...[
              label(t('الاسم الكامل','Nom complet','Full name')),
              TextFormField(controller:_name,textInputAction:TextInputAction.next,decoration:deco(t('اسمك الكامل','Votre nom complet','Your full name')),validator:(v)=>(v==null||v.trim().isEmpty)?t('أدخل اسمك','Entrez votre nom','Enter your name'):null),
              label(t('رقم الهاتف (اختياري)','Telephone (optionnel)','Phone (optional)')),
              TextFormField(controller:_phone,keyboardType:TextInputType.phone,textDirection:TextDirection.ltr,textInputAction:TextInputAction.next,decoration:deco('06 XX XX XX XX')),
            ],
            label(t('البريد الإلكتروني','Email','Email')),
            TextFormField(controller:_email,keyboardType:TextInputType.emailAddress,textDirection:TextDirection.ltr,textInputAction:TextInputAction.next,decoration:deco(t('عنوان بريدك الإلكتروني','Votre adresse e-mail','Your e-mail address')),validator:(v){ final s=(v??'').trim(); return (s.contains('@')&&s.contains('.'))?null:t('أدخل بريدا صحيحا','Email invalide','Enter a valid email'); }),
            label(t('كلمة السر','Mot de passe','Password')),
            TextFormField(controller:_pass,obscureText:hide,textDirection:TextDirection.ltr,textInputAction:signup?TextInputAction.next:TextInputAction.done,onFieldSubmitted:(_){ if(!signup&&!busy) _submit(); },decoration:deco(t('كلمة سر قوية','Un mot de passe fort','A strong password'),suffix:IconButton(icon:Icon(hide?Icons.visibility_off_outlined:Icons.visibility_outlined,color:const Color(0xFF9E9E9E)),onPressed:()=>setState(()=>hide=!hide))),validator:(v)=>(v==null||v.length<6)?t('6 أحرف على الأقل','6 caracteres minimum','At least 6 characters'):null),
            if(signup) ...[
              label(t('تأكيد كلمة السر','Confirmer le mot de passe','Confirm password')),
              TextFormField(controller:_pass2,obscureText:hide,textDirection:TextDirection.ltr,textInputAction:TextInputAction.done,onFieldSubmitted:(_){ if(!busy) _submit(); },decoration:deco(t('أعد كلمة السر','Repetez le mot de passe','Repeat the password')),validator:(v)=>v!=_pass.text?t('كلمتا السر غير متطابقتين','Les mots de passe different','Passwords do not match'):null),
            ],
            if(!signup) Align(alignment:AlignmentDirectional.centerStart,child:TextButton(style:TextButton.styleFrom(padding:EdgeInsets.zero,foregroundColor:const Color(0xFF424242)),onPressed:busy?null:_forgot,child:Text(t('نسيت كلمة السر؟','Mot de passe oublie ?','Forgot password?'),style:const TextStyle(fontSize:15)))),
            const SizedBox(height:14),
            SizedBox(height:56,child:ElevatedButton(onPressed:busy?null:_submit,style:ElevatedButton.styleFrom(backgroundColor:pink,foregroundColor:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),child:busy?const SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2.5,color:Colors.white)):Text(signup?t('إنشاء الحساب','Creer le compte','Create account'):t('متابعة','Continuer','Continue'),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w600)))),
            const SizedBox(height:22),
            Row(children:[const Expanded(child:Divider(color:Color(0xFFE0E0E0))),Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Text(t('أو','OU','OR'),style:const TextStyle(color:Color(0xFF9E9E9E),fontWeight:FontWeight.w600))),const Expanded(child:Divider(color:Color(0xFFE0E0E0)))]),
            const SizedBox(height:22),
            social('Google',const Text('G',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:Color(0xFF4285F4)))),
            const SizedBox(height:12),
            social('Apple',const Icon(Icons.apple,size:26,color:Colors.black)),
            const SizedBox(height:26),
            Wrap(crossAxisAlignment:WrapCrossAlignment.center,children:[
              Text(signup?t('عندك حساب؟ ','Vous avez un compte ? ','Already have an account? '):t('جديد على SellOra؟ ','Nouveau sur SellOra ? ','New to SellOra? '),style:const TextStyle(fontSize:16,color:Color(0xFF424242))),
              GestureDetector(onTap:busy?null:()=>_switch(!signup),child:Text(signup?t('سجّل الدخول','Connectez-vous','Log in'):t('ابدأ الآن ←','Commencer →','Get started →'),style:TextStyle(fontSize:16,fontWeight:FontWeight.w700,color:pink,decoration:TextDecoration.underline,decorationColor:pink))),
            ]),
            const SizedBox(height:44),
            Row(children:[
              Text(t('مساعدة   الخصوصية   الشروط','Aide   Confidentialite   Conditions','Help   Privacy   Terms'),style:const TextStyle(color:Color(0xFF616161),fontSize:14)),
              const Spacer(),
              const Icon(Icons.language_outlined,size:18,color:Color(0xFF616161)),
              const SizedBox(width:6),
              Text(widget.lang==0?'المغرب | العربية':(widget.lang==1?'Maroc | Français':'Morocco | English'),style:const TextStyle(color:Color(0xFF616161),fontSize:14)),
            ]),
          ])))),
        )),
      ),
    );
  }
}


// ============================================================
// صفحة خاصة: نسيت كلمة السر (رمز من Gmail + كلمة سر جديدة)
// ============================================================
class ForgotPasswordPage extends StatefulWidget {
  final String Function(String,String,[String?]) tr;
  final String Function(Object) errText;
  final int lang;
  final Color mainColor;
  final String initialEmail;
  const ForgotPasswordPage({super.key,required this.tr,required this.errText,required this.lang,required this.mainColor,this.initialEmail=''});
  @override State<ForgotPasswordPage> createState()=>_ForgotPasswordPageState();
}
class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email=TextEditingController(), _code=TextEditingController(), _pass=TextEditingController(), _pass2=TextEditingController();
  bool busy=false, sent=false, hide=true;
  String? error, info;
  String t(String ar,String fr,[String? en])=>widget.tr(ar,fr,en);
  @override void initState(){ super.initState(); _email.text=widget.initialEmail; }
  @override void dispose(){ _email.dispose(); _code.dispose(); _pass.dispose(); _pass2.dispose(); super.dispose(); }
  InputDecoration _deco(String label,IconData icon,{Widget? suffix,String? hint}){
    OutlineInputBorder b(Color c,double w)=>OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:w==0?BorderSide.none:BorderSide(color:c,width:w));
    return InputDecoration(labelText:label,hintText:hint,prefixIcon:Icon(icon,color:widget.mainColor),suffixIcon:suffix,filled:true,fillColor:const Color(0xFFF4F7F6),contentPadding:const EdgeInsets.symmetric(vertical:16,horizontal:12),border:b(Colors.transparent,0),enabledBorder:b(Colors.transparent,0),focusedBorder:b(widget.mainColor,1.6));
  }
  Widget _banner(String msg,bool isErr)=>Container(margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:isErr?const Color(0xFFFFEBEE):const Color(0xFFE8F5E9),borderRadius:BorderRadius.circular(12)),child:Row(children:[Icon(isErr?Icons.error_outline:Icons.check_circle_outline,color:isErr?const Color(0xFFE53935):const Color(0xFF2E7D32),size:22),const SizedBox(width:8),Expanded(child:Text(msg,style:TextStyle(color:isErr?const Color(0xFFB71C1C):const Color(0xFF1B5E20),fontSize:14)))]));
  Future<void> _sendCode() async {
    final email=_email.text.trim();
    if(!email.contains('@')||!email.contains('.')){ setState(()=>error=t('أدخل بريدا إلكترونيا صحيحا','Entrez un email valide','Enter a valid email')); return; }
    setState((){ busy=true; error=null; info=null; });
    try{
      await sb.auth.resetPasswordForEmail(email);
      if(mounted) setState((){ sent=true; info=t('أرسلنا رمز التفعيل إلى Gmail الخاص بك. افتح الرسالة وانسخ الرمز المكتوب بعد Your code، ولا تضغط رابط Reset password.','Code envoye a votre Gmail. Copiez le code apres Your code.','We sent the code to your Gmail. Copy the code after Your code; do not tap the Reset password link.'); });
    }catch(e){ if(mounted) setState(()=>error=widget.errText(e)); }
    if(mounted) setState(()=>busy=false);
  }
  Future<void> _reset() async {
    final code=_code.text.trim();
    if(code.length<6){ setState(()=>error=t('أدخل رمز التفعيل كاملا كما وصلك في Gmail','Entrez le code complet recu par Gmail','Enter the full code from Gmail')); return; }
    if(_pass.text.length<6){ setState(()=>error=t('كلمة السر الجديدة 6 أحرف على الأقل','6 caracteres minimum','New password at least 6 characters')); return; }
    if(_pass.text!=_pass2.text){ setState(()=>error=t('كلمتا السر غير متطابقتين','Les mots de passe different','Passwords do not match')); return; }
    setState((){ busy=true; error=null; info=null; });
    try{
      await sb.auth.verifyOTP(email:_email.text.trim(),token:code,type:OtpType.recovery);
      await sb.auth.updateUser(UserAttributes(password:_pass.text));
      if(mounted) Navigator.pop(context,true);
    }catch(e){ if(mounted) setState(()=>error=widget.errText(e)); }
    if(mounted) setState(()=>busy=false);
  }
  @override Widget build(BuildContext context){
    final main=widget.mainColor;
    return Directionality(textDirection:widget.lang==0?TextDirection.rtl:TextDirection.ltr,child:Scaffold(
      backgroundColor:const Color(0xFFF4F7F6),
      body:Stack(children:[
        Container(height:300,decoration:BoxDecoration(gradient:LinearGradient(colors:[main,const Color(0xFF00B4DB)],begin:Alignment.topRight,end:Alignment.bottomLeft),borderRadius:const BorderRadius.only(bottomLeft:Radius.circular(44),bottomRight:Radius.circular(44)))),
        SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(20,0,20,24),child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:Column(children:[
          Align(alignment:AlignmentDirectional.centerStart,child:const BackButton(color:Colors.white)),
          Container(width:88,height:88,decoration:const BoxDecoration(color:Colors.white,shape:BoxShape.circle,boxShadow:[BoxShadow(color:Color(0x33000000),blurRadius:16,offset:Offset(0,6))]),child:Icon(Icons.lock_reset_outlined,size:46,color:main)),
          const SizedBox(height:12),
          Text(t('نسيت كلمة السر؟','Mot de passe oublie ?','Forgot password?'),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:26,fontWeight:FontWeight.bold)),
          const SizedBox(height:4),
          Text(t('سنرسل رمز تفعيل إلى Gmail','Nous enverrons un code a votre Gmail','We will send a code to your Gmail'),style:const TextStyle(color:Color(0xE6FFFFFF),fontSize:15)),
          const SizedBox(height:22),
          Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(26),boxShadow:const [BoxShadow(color:Color(0x1A000000),blurRadius:24,offset:Offset(0,10))]),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            if(error!=null) _banner(error!,true),
            if(info!=null) _banner(info!,false),
            TextFormField(controller:_email,enabled:!sent,keyboardType:TextInputType.emailAddress,textDirection:TextDirection.ltr,decoration:_deco(t('البريد الإلكتروني','Email','Email'),Icons.mail_outline)),
            if(!sent) ...[
              const SizedBox(height:16),
              SizedBox(height:52,child:ElevatedButton(onPressed:busy?null:_sendCode,style:ElevatedButton.styleFrom(backgroundColor:main,foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),child:busy?const SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2.5,color:Colors.white)):Text(t('إرسال رمز التفعيل','Envoyer le code','Send code'),style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)))),
            ] else ...[
              const SizedBox(height:16),
              TextFormField(controller:_code,keyboardType:TextInputType.number,textDirection:TextDirection.ltr,textAlign:TextAlign.center,style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold,letterSpacing:6),decoration:_deco(t('رمز التفعيل من Gmail','Code recu par Gmail','Code from Gmail'),Icons.pin_outlined,hint:'--------')),
              const SizedBox(height:12),
              TextFormField(controller:_pass,obscureText:hide,textDirection:TextDirection.ltr,decoration:_deco(t('كلمة السر الجديدة','Nouveau mot de passe','New password'),Icons.lock_outline,suffix:IconButton(icon:Icon(hide?Icons.visibility_off_outlined:Icons.visibility_outlined),onPressed:()=>setState(()=>hide=!hide)))),
              const SizedBox(height:12),
              TextFormField(controller:_pass2,obscureText:hide,textDirection:TextDirection.ltr,decoration:_deco(t('تأكيد كلمة السر الجديدة','Confirmer le nouveau mot de passe','Confirm new password'),Icons.lock_reset_outlined)),
              const SizedBox(height:16),
              SizedBox(height:52,child:ElevatedButton(onPressed:busy?null:_reset,style:ElevatedButton.styleFrom(backgroundColor:main,foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),child:busy?const SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2.5,color:Colors.white)):Text(t('تعيين كلمة السر الجديدة','Definir le nouveau mot de passe','Set new password'),style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)))),
              const SizedBox(height:8),
              TextButton(onPressed:busy?null:_sendCode,child:Text(t('لم يصلني الرمز، أعد الإرسال','Renvoyer le code','Resend code'))),
              TextButton(onPressed:busy?null:()=>setState((){ sent=false; error=null; info=null; _code.clear(); }),child:Text(t('تغيير البريد الإلكتروني','Changer l email','Change email'))),
            ],
          ])),
        ]))))),
      ]),
    ));
  }
}


// أشكال متحركة خفيفة للرأس والبانرات
class _FloatShapes extends StatefulWidget { const _FloatShapes(); @override State<_FloatShapes> createState()=>_FloatShapesState(); }
class _FloatShapesState extends State<_FloatShapes> with SingleTickerProviderStateMixin {
  late final AnimationController _c=AnimationController(vsync:this,duration:const Duration(seconds:4))..repeat(reverse:true);
  @override void dispose(){ _c.dispose(); super.dispose(); }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:_c,builder:(context,_)=>Stack(children:[
    Positioned(top:4+_c.value*12,right:16,child:Container(width:64,height:64,decoration:const BoxDecoration(color:Color(0x1FFFFFFF),shape:BoxShape.circle))),
    Positioned(bottom:6+_c.value*14,left:14,child:Container(width:78,height:78,decoration:const BoxDecoration(color:Color(0x17FFFFFF),shape:BoxShape.circle))),
    Positioned(top:14-_c.value*8,left:26,child:Transform.rotate(angle:-0.25+_c.value*0.35,child:const Icon(Icons.shopping_bag_outlined,color:Color(0x59FFFFFF),size:30))),
    Positioned(bottom:16+_c.value*10,right:34,child:Transform.rotate(angle:0.3-_c.value*0.4,child:const Icon(Icons.local_offer_outlined,color:Color(0x59FFFFFF),size:26))),
    Positioned(top:38+_c.value*12,right:90,child:const Icon(Icons.star,color:Color(0x66FFFFFF),size:16)),
    Positioned(bottom:34-_c.value*9,left:110,child:const Icon(Icons.favorite,color:Color(0x4DFFFFFF),size:15)),
  ]));
}

class _Banner {
  final Color c1, c2;
  final String title, sub, btn;
  final IconData icon;
  final VoidCallback onTap;
  _Banner(this.c1,this.c2,this.title,this.sub,this.btn,this.icon,this.onTap);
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
    const numKb=TextInputType.numberWithOptions(decimal:true);
    return Directionality(textDirection:widget.lang==0?TextDirection.rtl:TextDirection.ltr,child:Scaffold(
      backgroundColor:const Color(0xFFF4F7F6),
      appBar:AppBar(title:Text(x==null?t('منتج جديد','Nouveau produit','New product'):t('تعديل المنتج','Modifier le produit','Edit product'))),
      body:Form(key:_form,child:ListView(padding:const EdgeInsets.fromLTRB(14,14,14,24),children:[
        if(_error!=null) Container(width:double.infinity,margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFFFEBEE),borderRadius:BorderRadius.circular(12)),child:Row(children:[const Icon(Icons.error_outline,color:Color(0xFFE53935)),const SizedBox(width:8),Expanded(child:Text(_error!,style:const TextStyle(color:Color(0xFFB71C1C))))])),
        _card(t('صورة المنتج','Photo du produit','Product photo'),Icons.photo_camera_outlined,[
          ClipRRect(borderRadius:BorderRadius.circular(16),child:Container(height:220,width:double.infinity,color:const Color(0xFFEFF3F2),child:_img!=null?Image.memory(_img!,fit:BoxFit.cover):(hasUrl?Image.network(url!,fit:BoxFit.cover,errorBuilder:(c,e,s)=>_placeholder()):_placeholder()))),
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
          _tf(_price,t('السعر *','Prix *','Price *'),Icons.payments_outlined,kb:numKb,dir:TextDirection.ltr,validator:(String? v){ final n=double.tryParse((v??'').replaceAll(',','.')); return (n==null||n<0)?t('أدخل سعرا صحيحا','Prix invalide','Enter a valid price'):null; }),
          _tf(_old,t('السعر قبل الخصم (اختياري)','Ancien prix (optionnel)','Old price (optional)'),Icons.local_offer_outlined,kb:numKb,dir:TextDirection.ltr,validator:(String? v){ final s=(v??'').trim(); if(s.isEmpty) return null; final o=double.tryParse(s.replaceAll(',','.')); final pr=double.tryParse(_price.text.replaceAll(',','.')); if(o==null) return t('رقم غير صحيح','Nombre invalide','Invalid number'); if(pr!=null&&o<=pr) return t('يجب أن يكون أكبر من السعر','Doit etre superieur au prix','Must be higher than the price'); return null; }),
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
  const TeamPage({super.key,required this.tr,required this.errText,required this.lang,required this.mainColor,required this.accentColor});
  @override State<TeamPage> createState()=>_TeamPageState();
}

class _TeamPageState extends State<TeamPage> {
  List<Map<String,dynamic>> users=[]; bool loading=true; String? error; String filter='all'; String q='';
  static const _roles=['admin','manager','accountant','customer'];
  String t(String ar,String fr,[String? en])=>widget.tr(ar,fr,en);
  TextDirection get _dir=>widget.lang==0?TextDirection.rtl:TextDirection.ltr;
  String? get me=>sb.auth.currentUser?.id;
  String roleLabel(String r)=>{'owner':t('مالك المنصة','Proprietaire','Company Owner'),'admin':t('مشرف عام','Super Admin','Super Admin'),'manager':t('مدير','Gerant','Manager'),'accountant':t('مسيّر','Gestionnaire','Operator'),'customer':t('عميل','Client','Customer')}[r]??r;
  Color roleColor(String r)=>{'owner':const Color(0xFFB8860B),'admin':const Color(0xFF6A1B9A),'manager':const Color(0xFF1565C0),'accountant':const Color(0xFFEF6C00),'customer':const Color(0xFF546E7A)}[r]??Colors.grey;

  IconData roleIcon(String r)=>{'owner':Icons.workspace_premium_outlined,'admin':Icons.shield_outlined,'manager':Icons.storefront_outlined,'accountant':Icons.receipt_long_outlined,'customer':Icons.shopping_bag_outlined}[r]??Icons.person_outline;
  String roleDesc(String r)=>{'owner':t('كل المتاجر والباقات والتحكم الكامل','Toutes les boutiques et controle total','All stores, plans and full control'),'admin':t('كل شيء + إدارة الفريق والإعدادات','Tout + equipe et reglages','Everything + team and settings'),'manager':t('المنتجات والمخزون + الطلبات والزبناء والمحاسبة','Produits, stock, commandes, clients, compta','Products, stock, orders, customers, accounting'),'accountant':t('الطلبات والزبناء والمحاسبة فقط','Commandes, clients, compta','Orders, customers, accounting only'),'customer':t('التسوق فقط، كل من يسجّل يبدأ هنا','Achats uniquement, par defaut','Shopping only, everyone starts here')}[r]??'';
  @override void initState(){ super.initState(); _load(); }

  Future<void> _load() async {
    setState((){ loading=true; error=null; });
    try{
      final r=await sb.from('profiles').select('id,full_name,phone,email,role,active,created_at').order('created_at');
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

  Future<void> _inviteDialog() async {
    final emailC = TextEditingController();
    String selRole = 'accountant';
    await showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => Directionality(
          textDirection: _dir,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
            child: Container(
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(3)))),
                const SizedBox(height: 18),
                Row(children: [
                  Container(width: 46, height: 46, decoration: BoxDecoration(color: widget.mainColor.withOpacity(0.12), borderRadius: BorderRadius.circular(14)), child: Icon(Icons.person_add_alt_1_outlined, color: widget.mainColor)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t('دعوة عضو جديد', 'Inviter un membre', 'Invite a member'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
                    Text(t('سيصله بريد لإنشاء حسابه بنفس الصلاحية', 'Il recevra un email pour creer son compte', 'They get an email to create their account'), style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
                  ])),
                  IconButton(icon: const Icon(Icons.close, color: Colors.grey), onPressed: () => Navigator.pop(c)),
                ]),
                const SizedBox(height: 18),
                TextField(
                  controller: emailC, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: t('البريد الإلكتروني', 'Email', 'Email'), hintText: 'name@email.com',
                    prefixIcon: const Icon(Icons.mail_outline),
                    filled: true, fillColor: const Color(0xFFF7F9F8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: widget.mainColor, width: 1.6)),
                  ),
                ),
                const SizedBox(height: 18),
                Text(t('اختر الصلاحية', 'Choisissez le role', 'Choose the role'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
                const SizedBox(height: 10),
                ...const ['accountant', 'manager', 'admin'].map((r) {
                  final sel = selRole == r; final col = roleColor(r);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () => setS(() => selRole = r), borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: sel ? col.withOpacity(0.08) : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: sel ? col : Colors.grey.shade200, width: sel ? 1.8 : 1),
                        ),
                        child: Row(children: [
                          Container(width: 42, height: 42, decoration: BoxDecoration(color: col.withOpacity(0.14), borderRadius: BorderRadius.circular(13)), child: Icon(roleIcon(r), color: col)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(roleLabel(r), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: sel ? col : const Color(0xFF263238))),
                            Text(roleDesc(r), style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                          ])),
                          Icon(sel ? Icons.check_circle : Icons.circle_outlined, color: sel ? col : Colors.grey.shade300),
                        ]),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                SizedBox(height: 54, child: ElevatedButton.icon(
                  onPressed: () async {
                    final em = emailC.text.trim();
                    if (!em.contains('@')) { _snack(t('أدخل بريداً صحيحاً', 'Email invalide', 'Enter a valid email')); return; }
                    Navigator.pop(c);
                    try {
                      final res = await sb.rpc('invite_member', params: {'p_email': em, 'p_role': selRole});
                      _snack('${t('النتيجة:', 'Resultat:', 'Result:')} $res');
                      await _load();
                    } catch (e) { _snack(widget.errText(e)); }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: widget.mainColor, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  icon: const Icon(Icons.send_outlined, size: 20),
                  label: Text(t('إرسال الدعوة', 'Envoyer l invitation', 'Send invite'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                )),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(String s,Color c)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),decoration:BoxDecoration(color:c.withOpacity(0.12),borderRadius:BorderRadius.circular(20)),child:Text(s,style:TextStyle(color:c,fontSize:12,fontWeight:FontWeight.w600)));

  Widget _chip(String key,String label,int n){
    final sel=filter==key;
    return Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:InkWell(
      onTap:()=>setState(()=>filter=key),borderRadius:BorderRadius.circular(24),
      child:Container(
        padding:const EdgeInsets.symmetric(horizontal:16,vertical:10),
        decoration:BoxDecoration(color:sel?widget.accentColor:Colors.white,borderRadius:BorderRadius.circular(24),border:Border.all(color:sel?widget.accentColor:Colors.grey.shade300)),
        child:Row(mainAxisSize:MainAxisSize.min,children:[
          if(sel) ...[const Icon(Icons.check,size:16,color:Colors.white),const SizedBox(width:5)],
          Text('$label  $n',style:TextStyle(fontSize:13.5,fontWeight:FontWeight.w700,color:sel?Colors.white:const Color(0xFF37474F))),
        ]),
      ),
    ));
  }

  Widget _stat(String label,int n,IconData icon){
    return Expanded(child:Column(children:[
      Icon(icon,color:Colors.white.withOpacity(0.9),size:20),
      const SizedBox(height:4),
      Text('$n',style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900)),
      Text(label,style:TextStyle(color:Colors.white.withOpacity(0.85),fontSize:11.5)),
    ]));
  }

  Widget _roleRow(String r){
    final col=roleColor(r);
    return Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(children:[
      Container(width:36,height:36,decoration:BoxDecoration(color:col.withOpacity(0.13),borderRadius:BorderRadius.circular(11)),child:Icon(roleIcon(r),color:col,size:19)),
      const SizedBox(width:11),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(roleLabel(r),style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:col)),
        Text(roleDesc(r),style:TextStyle(fontSize:11.5,color:Colors.grey.shade600)),
      ])),
    ]));
  }

  Widget _userTile(Map<String,dynamic> u){
    final r=((u['role']??'customer') as String); final active=u['active']!=false; final isMe=u['id']==me;
    final name=((u['full_name']??'') as String).trim(); final email=((u['email']??'') as String); final phone=((u['phone']??'') as String);
    final col=roleColor(r);
    final initial=(name.isNotEmpty?name:(email.isNotEmpty?email:'?')).substring(0,1).toUpperCase();
    return Container(
      margin:const EdgeInsets.only(bottom:10),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20),border:Border.all(color:isMe?widget.mainColor.withOpacity(0.5):Colors.grey.shade200,width:isMe?1.6:1),boxShadow:[BoxShadow(color:Colors.black.withOpacity(0.04),blurRadius:10,offset:const Offset(0,3))]),
      child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
        Stack(children:[
          Container(width:54,height:54,decoration:BoxDecoration(color:col.withOpacity(0.14),borderRadius:BorderRadius.circular(18)),child:Center(child:Text(initial,style:TextStyle(color:col,fontWeight:FontWeight.w900,fontSize:22)))),
          PositionedDirectional(end:0,bottom:0,child:Container(width:14,height:14,decoration:BoxDecoration(color:active?const Color(0xFF2ECC71):const Color(0xFFE53935),shape:BoxShape.circle,border:Border.all(color:Colors.white,width:2.5)))),
        ]),
        const SizedBox(width:13),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(name.isEmpty?email:name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16,color:Color(0xFF1A1A2E))),
          if(name.isNotEmpty&&email.isNotEmpty) Padding(padding:const EdgeInsets.only(top:2),child:Row(children:[Icon(Icons.mail_outline,size:13,color:Colors.grey.shade500),const SizedBox(width:4),Expanded(child:Text(email,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:Colors.grey.shade600,fontSize:12.5)))])),
          if(phone.isNotEmpty) Padding(padding:const EdgeInsets.only(top:2),child:Row(children:[Icon(Icons.phone_outlined,size:13,color:Colors.grey.shade500),const SizedBox(width:4),Text(phone,style:TextStyle(color:Colors.grey.shade600,fontSize:12.5))])),
          const SizedBox(height:8),
          Wrap(spacing:6,runSpacing:4,children:[_pill(roleLabel(r),col),if(!active) _pill(t('موقوف','Suspendu','Suspended'),const Color(0xFFE53935)),if(isMe) _pill(t('أنت','Vous','You'),widget.mainColor)]),
        ])),
        if(!isMe) PopupMenuButton<String>(tooltip:t('إجراءات','Actions','Actions'),icon:Icon(Icons.more_vert,color:Colors.grey.shade600),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),onSelected:(v){ if(v=='toggle'){ _setActive(u,!active); } else { _setRole(u,v); } },itemBuilder:(c)=>[
          ..._roles.where((x)=>x!=r).map((x)=>PopupMenuItem<String>(value:x,child:Row(children:[Icon(roleIcon(x),color:roleColor(x),size:20),const SizedBox(width:9),Text('${t('تعيين:','Definir:','Set as:')} ${roleLabel(x)}')]))),
          const PopupMenuDivider(),
          PopupMenuItem<String>(value:'toggle',child:Row(children:[Icon(active?Icons.block:Icons.check_circle_outline,color:active?const Color(0xFFE53935):const Color(0xFF2E7D32),size:20),const SizedBox(width:9),Text(active?t('إيقاف الحساب','Suspendre le compte','Suspend account'):t('تفعيل الحساب','Reactiver le compte','Reactivate account'))])),
        ]),
      ])),
    );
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
    final nStaff=users.where((u)=>(u['role']??'customer')!='customer').length;
    final nCust=users.length-nStaff;
    final nSusp=users.where((u)=>u['active']==false).length;
    return Directionality(textDirection:_dir,child:Scaffold(
      backgroundColor:const Color(0xFFF4F7F6),
      appBar:AppBar(
        title:Text(t('إدارة الفريق والصلاحيات','Equipe et permissions','Team and permissions'),style:const TextStyle(fontWeight:FontWeight.w800)),
        actions:[
          IconButton(icon:const Icon(Icons.refresh),tooltip:t('تحديث','Actualiser','Refresh'),onPressed:_load),
        ],
      ),
      floatingActionButton:FloatingActionButton.extended(
        onPressed:_inviteDialog,backgroundColor:widget.mainColor,foregroundColor:Colors.white,
        icon:const Icon(Icons.person_add_alt_1_outlined),
        label:Text(t('دعوة عضو','Inviter','Invite member'),style:const TextStyle(fontWeight:FontWeight.w700)),
      ),
      body:Column(children:[
        Container(
          margin:const EdgeInsets.fromLTRB(12,12,12,10),padding:const EdgeInsets.symmetric(horizontal:8,vertical:16),
          decoration:BoxDecoration(gradient:LinearGradient(colors:[widget.mainColor,widget.accentColor],begin:AlignmentDirectional.topStart,end:AlignmentDirectional.bottomEnd),borderRadius:BorderRadius.circular(22),boxShadow:[BoxShadow(color:widget.mainColor.withOpacity(0.3),blurRadius:14,offset:const Offset(0,6))]),
          child:Row(children:[
            _stat(t('الكل','Total','Total'),users.length,Icons.groups_outlined),
            _stat(t('الفريق','Equipe','Staff'),nStaff,Icons.shield_outlined),
            _stat(t('العملاء','Clients','Customers'),nCust,Icons.shopping_bag_outlined),
            _stat(t('الموقوفون','Suspendus','Suspended'),nSusp,Icons.block_outlined),
          ]),
        ),
        Container(
          margin:const EdgeInsets.fromLTRB(12,0,12,10),padding:const EdgeInsets.fromLTRB(14,12,14,8),
          decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20),border:Border.all(color:Colors.grey.shade200)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[const Icon(Icons.shield_outlined,color:Color(0xFF6A1B9A),size:20),const SizedBox(width:7),Text(t('تسلسل الصلاحيات','Hierarchie des roles','Permission levels'),style:const TextStyle(fontSize:15.5,fontWeight:FontWeight.w800,color:Color(0xFF1A1A2E)))]),
            const SizedBox(height:4),
            _roleRow('owner'),_roleRow('admin'),_roleRow('manager'),_roleRow('accountant'),_roleRow('customer'),
          ]),
        ),
        Padding(padding:const EdgeInsets.fromLTRB(12,0,12,0),child:TextField(onChanged:(v)=>setState(()=>q=v),decoration:InputDecoration(hintText:t('بحث بالاسم أو البريد أو الهاتف','Rechercher...','Search by name, email or phone'),prefixIcon:const Icon(Icons.search),filled:true,fillColor:Colors.white,contentPadding:const EdgeInsets.symmetric(vertical:13),border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide(color:Colors.grey.shade200)),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide(color:Colors.grey.shade200)),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide(color:widget.mainColor,width:1.6))))),
        SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8,vertical:10),child:Row(children:[
          _chip('all',t('الكل','Tous','All'),users.length),_chip('staff',t('الفريق','Equipe','Staff'),nStaff),_chip('customer',t('العملاء','Clients','Customers'),nCust),_chip('suspended',t('الموقوفون','Suspendus','Suspended'),nSusp),
        ])),
        Expanded(child:loading?const Center(child:CircularProgressIndicator()):(error!=null?Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.cloud_off,size:48,color:Colors.grey),const SizedBox(height:8),Text(error!,textAlign:TextAlign.center),const SizedBox(height:10),ElevatedButton.icon(onPressed:_load,icon:const Icon(Icons.refresh),label:Text(t('إعادة المحاولة','Reessayer','Retry')))]))):(list.isEmpty?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.person_search_outlined,size:56,color:Colors.grey.shade400),const SizedBox(height:10),Text(t('لا توجد حسابات هنا','Aucun compte ici','No accounts here'),style:TextStyle(color:Colors.grey.shade600,fontSize:15))])):RefreshIndicator(onRefresh:_load,child:ListView.builder(padding:const EdgeInsets.fromLTRB(12,2,12,90),itemCount:list.length,itemBuilder:(c,i)=>_userTile(list[i])))))),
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
        final det=(d is Map)?d.entries.map((e)=>'${e.key}: ${e.value}').join(' • '):'';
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

class _Nav {
  final List<int> tabs;
  final BottomNavigationBarItem item;
  _Nav(this.tabs,this.item);
}
