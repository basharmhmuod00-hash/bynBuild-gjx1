
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const storePhone='967773542908', adminPin='773331';
const cream=Color(0xFFF7F2E9), ink=Color(0xFF443A32), gold=Color(0xFFB18A55);
const channel=MethodChannel('bashar_gifts/whatsapp');
void main()=>runApp(const BasharApp());

class BasharApp extends StatelessWidget {
 const BasharApp({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(
  debugShowCheckedModeBanner:false,title:'BASHAR GIFTS',
  theme:ThemeData(useMaterial3:true,scaffoldBackgroundColor:cream,colorScheme:ColorScheme.fromSeed(seedColor:gold,surface:cream),
   appBarTheme:const AppBarTheme(backgroundColor:cream,foregroundColor:ink,centerTitle:true,elevation:0)),
  home:const HomePage());
}
class Gift {
 final String path; final bool asset;
 Gift(this.path,{this.asset=false});
 Map<String,dynamic> toJson()=>{'path':path,'asset':asset};
 factory Gift.fromJson(Map m)=>Gift(m['path'],asset:m['asset']==true);
}
class HomePage extends StatefulWidget {const HomePage({super.key}); @override State<HomePage> createState()=>_HomePageState();}
class _HomePageState extends State<HomePage>{
 final picker=ImagePicker(); List<Gift> gifts=[]; List<Map<String,dynamic>> orders=[];
 int tab=0; bool loading=true;
 Future<SharedPreferences> get prefs=>SharedPreferences.getInstance();
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{
  final s=await prefs; gifts=[for(int i=1;i<=21;i++)Gift('assets/gifts/${i.toString().padLeft(2,'0')}.jpg',asset:true)];
  final raw=s.getString('custom_gifts'); if(raw!=null)gifts.addAll((jsonDecode(raw) as List).map((e)=>Gift.fromJson(e)));
  orders=(jsonDecode(s.getString('orders')??'[]') as List).map((e)=>Map<String,dynamic>.from(e)).toList();
  if(mounted)setState(()=>loading=false);
 }
 Future<void> _saveGifts()async{final s=await prefs;s.setString('custom_gifts',jsonEncode(gifts.where((g)=>!g.asset).map((g)=>g.toJson()).toList()));}
 Future<void> _saveOrders()async{final s=await prefs;s.setString('orders',jsonEncode(orders));}
 Future<File?> _pickAndCopy()async{
  final x=await picker.pickImage(source:ImageSource.gallery,imageQuality:82,maxWidth:1800);if(x==null)return null;
  final d=await getApplicationDocumentsDirectory();return File(x.path).copy('${d.path}/${DateTime.now().microsecondsSinceEpoch}_${p.basename(x.path)}');
 }
 Future<void> _addGift()async{final f=await _pickAndCopy();if(f!=null){setState(()=>gifts.add(Gift(f.path)));await _saveGifts();}}
 Future<void> _admin()async{
  final c=TextEditingController();
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('دخول صاحب المتجر'),
   content:TextField(controller:c,keyboardType:TextInputType.number,obscureText:true,decoration:const InputDecoration(labelText:'رمز الإدارة')),
   actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text==adminPin),child:const Text('دخول'))]));
  if(ok==true&&mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>AdminPage(orders:orders,gifts:gifts,onAdd:_addGift,
   onDelete:(g)async{setState(()=>gifts.remove(g));await _saveGifts();},
   onUpdate:(i,s)async{orders[i]['status']=s;await _saveOrders();})));
  else if(ok==false&&c.text.isNotEmpty&&mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('رمز الإدارة غير صحيح')));
 }
 void _order(Gift? gift)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>OrderPage(gift:gift,onSubmit:(data)async{
  final id='BG${DateTime.now().millisecondsSinceEpoch}';data['id']=id;data['status']='جديد';orders.insert(0,data);await _saveOrders();await _sendWhatsApp(data);
 })));
 Future<void> _sendWhatsApp(Map<String,dynamic> o)async{
  final msg='طلب هدية جديد من BASHAR GIFTS\nرقم الطلب: ${o['id']}\nاسم العميل: ${o['customer']}\nهاتف العميل: ${o['phone']}\nاسم المستلم: ${o['recipient']}\nهاتف المستلم: ${o['recipientPhone']}\nالعنوان: ${o['address']}\nالهدية: ${o['giftName']}\nملاحظات: ${o['note']}';
  final paths=<String>[];
  if(o['giftPath']!=null){
   if(o['giftAsset']==true){
    final bytes=await rootBundle.load(o['giftPath']);
    final dir=await getApplicationDocumentsDirectory();
    final image=File('${dir.path}/selected_gift_${o['id']}.jpg');
    await image.writeAsBytes(bytes.buffer.asUint8List());paths.add(image.path);
   }else{paths.add(o['giftPath']);}
  }
  if(o['customerPhoto']!=null)paths.add(o['customerPhoto']);
  try{
   if(paths.isNotEmpty){await channel.invokeMethod('shareWhatsApp',{'paths':paths,'text':msg});}
   else{final uri=Uri.parse('https://wa.me/$storePhone?text=${Uri.encodeComponent(msg)}');if(!await launchUrl(uri,mode:LaunchMode.externalApplication))throw Exception('تعذر فتح واتساب');}
  }catch(e){
   if(paths.isNotEmpty){try{await SharePlus.instance.share(ShareParams(files:paths.map((x)=>XFile(x)).toList(),text:msg));}
    catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر إرفاق الصور. تأكد من تثبيت واتساب.')));}}
   else if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح واتساب.'))); 
  }
 }
 @override Widget build(BuildContext context){
  if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));
  return Scaffold(appBar:AppBar(title:const Text('BASHAR GIFTS',style:TextStyle(fontWeight:FontWeight.w800,letterSpacing:1.4))),
   body:tab==0?_home():_gallery(),
   bottomNavigationBar:NavigationBar(backgroundColor:Colors.white,selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),
    destinations:const [NavigationDestination(icon:Icon(Icons.home_outlined),label:'الرئيسية'),NavigationDestination(icon:Icon(Icons.photo_library_outlined),label:'معرض الهدايا')]),
   floatingActionButton:FloatingActionButton.extended(backgroundColor:ink,foregroundColor:Colors.white,onPressed:_admin,
    icon:const Icon(Icons.admin_panel_settings_outlined),label:const Text('لوحة التحكم')));
 }
 Widget _home()=>SingleChildScrollView(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(25)),
   child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('كل هدية… حكاية جميلة',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),const Text('اختر هديتك ودع التفاصيل علينا',style:TextStyle(color:Color(0xFFE9DCC8))),
    const SizedBox(height:18),FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:Colors.white),
     onPressed:()=>_order(null),icon:const Icon(Icons.card_giftcard),label:const Text('اطلب هديتك الآن'))])),
  const SizedBox(height:22),_section('مختارات من الهدايا',()=>setState(()=>tab=1)),const SizedBox(height:12),
  SizedBox(height:225,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:gifts.length,separatorBuilder:(_,__)=>const SizedBox(width:12),
   itemBuilder:(c,i)=>_giftCard(gifts[i],165))),
  const SizedBox(height:20),_section('خطوات الطلب',null),
  const _Info(icon:Icons.image_outlined,title:'اختر صورة الهدية',sub:'تصفح المعرض أو أرفق صورة من هاتفك'),
  const _Info(icon:Icons.edit_note,title:'أدخل بيانات الطلب',sub:'بيانات العميل والمستلم وعنوان التوصيل'),
  const _Info(icon:Icons.chat_outlined,title:'أرسل عبر واتساب',sub:'يظهر رقم طلبك مع التفاصيل والصور'),const SizedBox(height:80)
 ]));
 Widget _gallery()=>Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Text('معرض الهدايا',textAlign:TextAlign.right,style:TextStyle(fontSize:22,fontWeight:FontWeight.bold,color:ink)),
  const Text('اختر التصميم الذي يعجبك لبدء الطلب',textAlign:TextAlign.right,style:TextStyle(color:Colors.black54)),
  const SizedBox(height:12),Expanded(child:GridView.builder(itemCount:gifts.length,gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:.78,crossAxisSpacing:12,mainAxisSpacing:12),
   itemBuilder:(c,i)=>_giftCard(gifts[i],double.infinity)))
 ]));
 Widget _section(String t,VoidCallback? fn)=>Row(children:[Expanded(child:Text(t,textAlign:TextAlign.right,style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold,color:ink))),if(fn!=null)TextButton(onPressed:fn,child:const Text('عرض الكل'))]);
 Widget _giftCard(Gift g,double w)=>GestureDetector(onTap:()=>_order(g),child:Container(width:w,decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),boxShadow:[BoxShadow(color:Colors.black.withValues(alpha:.06),blurRadius:10)]),
  child:Column(children:[Expanded(child:ClipRRect(borderRadius:const BorderRadius.vertical(top:Radius.circular(18)),child:g.asset?Image.asset(g.path,fit:BoxFit.cover,width:double.infinity):Image.file(File(g.path),fit:BoxFit.cover,width:double.infinity))),
   const Padding(padding:EdgeInsets.all(10),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(Icons.card_giftcard,color:gold,size:17),SizedBox(width:6),Text('اطلب هذه الهدية',style:TextStyle(fontWeight:FontWeight.w600,color:ink))]))])));
}
class OrderPage extends StatefulWidget{
 final Gift? gift;final Future<void> Function(Map<String,dynamic>) onSubmit;
 const OrderPage({super.key,required this.gift,required this.onSubmit});
 @override State<OrderPage> createState()=>_OrderPageState();
}
class _OrderPageState extends State<OrderPage>{
 final form=GlobalKey<FormState>();final c=TextEditingController(),ph=TextEditingController(),r=TextEditingController(),rp=TextEditingController(),a=TextEditingController(),n=TextEditingController();
 File? photo;bool sending=false;
 Future<void> _attach()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:82,maxWidth:1800);if(x==null)return;
  final d=await getApplicationDocumentsDirectory();final f=await File(x.path).copy('${d.path}/customer_${DateTime.now().microsecondsSinceEpoch}${p.extension(x.path)}');setState(()=>photo=f);}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('بيانات طلب الهدية')),
  body:Form(key:form,child:ListView(padding:const EdgeInsets.all(18),children:[
   if(widget.gift!=null)Container(height:180,clipBehavior:Clip.antiAlias,decoration:BoxDecoration(borderRadius:BorderRadius.circular(18)),
    child:widget.gift!.asset?Image.asset(widget.gift!.path,fit:BoxFit.cover):Image.file(File(widget.gift!.path),fit:BoxFit.cover)),
   const SizedBox(height:16),const Text('بيانات العميل',textAlign:TextAlign.right,style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:ink)),
   _field(c,'اسم العميل'),_field(ph,'رقم هاتف العميل',phone:true),
   const SizedBox(height:8),const Text('بيانات المستلم',textAlign:TextAlign.right,style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:ink)),
   _field(r,'اسم المستلم'),_field(rp,'رقم هاتف المستلم',phone:true),_field(a,'عنوان التوصيل',lines:2),_field(n,'ملاحظات أو تفاصيل إضافية',lines:3,requiredField:false),
   const SizedBox(height:12),OutlinedButton.icon(onPressed:_attach,icon:const Icon(Icons.add_photo_alternate_outlined),label:const Text('إرفاق صورة من هاتفك')),
   if(photo!=null)Padding(padding:const EdgeInsets.only(top:10),child:ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.file(photo!,height:150,fit:BoxFit.cover))),
   const SizedBox(height:22),FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:ink,padding:const EdgeInsets.all(16)),
    onPressed:sending?null:()async{if(!form.currentState!.validate())return;setState(()=>sending=true);
     await widget.onSubmit({'customer':c.text,'phone':ph.text,'recipient':r.text,'recipientPhone':rp.text,'address':a.text,'note':n.text,
      'giftName':widget.gift==null?'هدية حسب الطلب':'هدية من المعرض','giftPath':widget.gift?.path,'giftAsset':widget.gift?.asset??false,'customerPhoto':photo?.path});
     if(mounted){setState(()=>sending=false);Navigator.pop(context);}},
    icon:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.send),
    label:Text(sending?'جارٍ تجهيز الطلب...':'تأكيد الطلب وإرسال واتساب')),const SizedBox(height:20)
  ])));
 Widget _field(TextEditingController ctl,String label,{bool phone=false,int lines=1,bool requiredField=true})=>Padding(padding:const EdgeInsets.only(top:12),
  child:TextFormField(controller:ctl,maxLines:lines,textDirection:TextDirection.rtl,keyboardType:phone?TextInputType.phone:TextInputType.text,
   decoration:InputDecoration(labelText:label,filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)),
   validator:(v)=>requiredField&&(v==null||v.trim().isEmpty)?'هذا الحقل مطلوب':null));
}
class AdminPage extends StatefulWidget{
 final List<Map<String,dynamic>> orders;final Future<void> Function(int,String) onUpdate;final List<Gift> gifts;final Future<void> Function(Gift) onDelete;final Future<void> Function() onAdd;
 const AdminPage({super.key,required this.orders,required this.onUpdate,required this.gifts,required this.onDelete,required this.onAdd});
 @override State<AdminPage> createState()=>_AdminPageState();
}
class _AdminPageState extends State<AdminPage>{
 @override Widget build(BuildContext context)=>DefaultTabController(length:2,child:Scaffold(appBar:AppBar(title:const Text('لوحة تحكم المتجر'),bottom:const TabBar(tabs:[Tab(text:'الطلبات'),Tab(text:'إدارة المعرض')])),
  body:TabBarView(children:[
   widget.orders.isEmpty?const Center(child:Text('لا توجد طلبات محفوظة على هذا الجهاز')):ListView.builder(padding:const EdgeInsets.all(12),itemCount:widget.orders.length,
    itemBuilder:(c,i){final o=widget.orders[i];return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     Text('رقم الطلب: ${o['id']}',textAlign:TextAlign.right,style:const TextStyle(fontWeight:FontWeight.bold,color:gold)),
     Text('${o['customer']} ← ${o['recipient']}',textAlign:TextAlign.right),Text('الهاتف: ${o['phone']} | المستلم: ${o['recipientPhone']}',textAlign:TextAlign.right),
     Text('العنوان: ${o['address']}',textAlign:TextAlign.right),Text('الحالة: ${o['status']}',textAlign:TextAlign.right),
     DropdownButton<String>(isExpanded:true,value:['جديد','قيد التجهيز','تم التوصيل','ملغي'].contains(o['status'])?o['status']:'جديد',
      items:['جديد','قيد التجهيز','تم التوصيل','ملغي'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),
      onChanged:(s)async{if(s!=null){await widget.onUpdate(i,s);setState((){});}})
    ])));}),
   Column(children:[Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(onPressed:()async{await widget.onAdd();setState((){});},icon:const Icon(Icons.add_photo_alternate),label:const Text('إضافة صورة جديدة'))),
    Expanded(child:GridView.builder(padding:const EdgeInsets.all(12),itemCount:widget.gifts.length,gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3,crossAxisSpacing:8,mainAxisSpacing:8),
     itemBuilder:(c,i){final g=widget.gifts[i];return Stack(fit:StackFit.expand,children:[ClipRRect(borderRadius:BorderRadius.circular(10),child:g.asset?Image.asset(g.path,fit:BoxFit.cover):Image.file(File(g.path),fit:BoxFit.cover)),
      if(!g.asset)Positioned(top:0,left:0,child:IconButton(onPressed:()async{await widget.onDelete(g);setState((){});},icon:const Icon(Icons.delete,color:Colors.red))) ]);} ))
   ])
  ])));
}
class _Info extends StatelessWidget{
 final IconData icon;final String title,sub;const _Info({required this.icon,required this.title,required this.sub});
 @override Widget build(BuildContext context)=>ListTile(contentPadding:EdgeInsets.zero,leading:CircleAvatar(backgroundColor:Colors.white,child:Icon(icon,color:gold)),
  title:Text(title,textAlign:TextAlign.right,style:const TextStyle(fontWeight:FontWeight.bold,color:ink)),subtitle:Text(sub,textAlign:TextAlign.right));
}
