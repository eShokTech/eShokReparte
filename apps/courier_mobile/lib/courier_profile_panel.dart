// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'data/reparte_api.dart';

class CourierProfilePanel extends StatefulWidget {
  const CourierProfilePanel({required this.api, required this.token, required this.profile, required this.onSaved, super.key});
  final ReparteApi api; final String token; final Map<String,dynamic> profile; final Future<void> Function() onSaved;
  @override State<CourierProfilePanel> createState()=>_CourierProfilePanelState();
}
class _CourierProfilePanelState extends State<CourierProfilePanel> {
  final _key=GlobalKey<FormState>();
  late final Map<String,TextEditingController> f;
  late String vehicle;
  late Future<List<Map<String,dynamic>>> docs;
  bool saving=false; String? busy,error,message;
  Set<String> get requiredTypes => {'identity_front','identity_back','proof_of_address', if (vehicle == 'motorcycle' || vehicle == 'car' || vehicle == 'van') ...{'driving_license','vehicle_registration','vehicle_insurance'}};
  static const types=< (String,String) >[
    ('identity_front','Identificación, frente'),('identity_back','Identificación, reverso'),('driving_license','Licencia de conducir'),('vehicle_registration','Tarjeta de circulación'),('vehicle_insurance','Seguro del vehículo'),('proof_of_address','Comprobante de domicilio'),('profile_photo','Fotografía de perfil')
  ];
  bool get editable=>const {'draft','needs_information','rejected'}.contains(widget.profile['verification_status']);
  @override void initState(){super.initState(); f={for(final k in ['address','city','state','postal_code','emergency_contact_name','emergency_contact_phone','vehicle_make','vehicle_model','vehicle_year','vehicle_color','vehicle_plate']) k:TextEditingController(text:widget.profile[k]?.toString()??'')}; vehicle=widget.profile['vehicle_type'] as String? ?? 'motorcycle'; docs=widget.api.courierDocuments(widget.token);}
  @override void dispose(){for(final c in f.values){c.dispose();} super.dispose();}
  Future<void> save() async {if(!_key.currentState!.validate())return; setState(()=>saving=true); try {final data=<String,Object?>{for(final e in f.entries)e.key:e.value.text.trim().isEmpty?null:e.value.text.trim(),'vehicle_type':vehicle,'vehicle_year':int.tryParse(f['vehicle_year']!.text)}; await widget.api.updateCourierProfile(widget.token,data); await widget.onSaved(); if(mounted)setState(()=>message='Expediente guardado.');} on ApiException catch(e){if(mounted)setState(()=>error=e.message);} catch(_){if(mounted)setState(()=>error='No se pudieron guardar los datos.');} finally{if(mounted)setState(()=>saving=false);}}
  Future<void> upload(String type,String label) async {setState(()=>busy=type); try {final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:const ['pdf','jpg','jpeg','png','webp'],withData:true); if(picked==null||picked.files.isEmpty)return; final file=picked.files.single; final bytes=file.bytes; if(bytes==null||bytes.isEmpty)throw const ApiException('No se pudo leer el archivo.'); if(bytes.length>8*1024*1024)throw const ApiException('El archivo supera 8 MB.'); final ext=(file.extension??'').toLowerCase(); final mime=switch(ext){'pdf'=>'application/pdf','jpg'||'jpeg'=>'image/jpeg','png'=>'image/png','webp'=>'image/webp',_=>'application/octet-stream'}; await widget.api.uploadCourierDocument(token:widget.token,documentType:type,filename:file.name,bytes:bytes,mimeType:mime); if(mounted){setState(()=>docs=widget.api.courierDocuments(widget.token));setState(()=>message=label+' enviado para revisión.');}} on ApiException catch(e){if(mounted)setState(()=>error=e.message);} catch(_){if(mounted)setState(()=>error='No se pudo subir el archivo.');} finally{if(mounted)setState(()=>busy=null);}}
  Widget field(String k,String label,{bool required=false,TextInputType? keyboard})=>Padding(padding:const EdgeInsets.only(bottom:9),child:TextFormField(controller:f[k],enabled:editable,keyboardType:keyboard,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder()),validator:required?(v)=>v==null||v.trim().isEmpty?'Campo obligatorio':null:null));
  @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Mi expediente',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
    const Text('Datos personales, contacto de emergencia y vehículo.'),
    const SizedBox(height:12),
    Form(key:_key,child:Column(children:[
      field('address','Calle y número',required:true),Row(children:[Expanded(child:field('city','Ciudad',required:true)),const SizedBox(width:8),Expanded(child:field('state','Estado',required:true))]),field('postal_code','Código postal'),
      const ListTile(title:Text('Contacto de emergencia',style:TextStyle(fontWeight:FontWeight.w800)),contentPadding:EdgeInsets.zero),
      field('emergency_contact_name','Nombre',required:true),field('emergency_contact_phone','Teléfono',required:true,keyboard:TextInputType.phone),
      const ListTile(title:Text('Vehículo',style:TextStyle(fontWeight:FontWeight.w800)),contentPadding:EdgeInsets.zero),
      DropdownButtonFormField<String>(initialValue:vehicle,decoration:const InputDecoration(labelText:'Tipo de vehículo',border:OutlineInputBorder()),items:const [DropdownMenuItem(value:'motorcycle',child:Text('Motocicleta')),DropdownMenuItem(value:'bicycle',child:Text('Bicicleta')),DropdownMenuItem(value:'car',child:Text('Automóvil')),DropdownMenuItem(value:'van',child:Text('Camioneta')),DropdownMenuItem(value:'walking',child:Text('A pie'))],onChanged:editable?(v){if(v!=null)setState(()=>vehicle=v);}:null),
      Row(children:[Expanded(child:field('vehicle_make','Marca')),const SizedBox(width:8),Expanded(child:field('vehicle_model','Modelo'))]),
      Row(children:[Expanded(child:field('vehicle_year','Año',keyboard:TextInputType.number)),const SizedBox(width:8),Expanded(child:field('vehicle_color','Color'))]),field('vehicle_plate','Placas'),
      if(editable)SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:saving?null:save,icon:saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.save),label:const Text('Guardar expediente'))) else const Text('Edición bloqueada durante la revisión o tras la aprobación.')
    ])),
    const Divider(height:28),const Text('Documentos de verificación',style:TextStyle(fontWeight:FontWeight.w800)),
    const Text('PDF, JPG, PNG o WEBP. Máximo 8 MB por archivo.',style:TextStyle(fontSize:12)),
    const SizedBox(height:6),
    const Text('Obligatorios: identificación por ambos lados y comprobante de domicilio. Para motocicleta, automóvil o camioneta también se requiere licencia, tarjeta de circulación y seguro vigente.',style:TextStyle(fontSize:12)),
    FutureBuilder<List<Map<String,dynamic>>>(future:docs,builder:(context,s){if(s.connectionState==ConnectionState.waiting)return const LinearProgressIndicator();if(s.hasError)return TextButton(onPressed:()=>setState(()=>docs=widget.api.courierDocuments(widget.token)),child:const Text('Reintentar carga'));final all=s.data??const [];return Column(children:types.map((t){final found=all.where((d)=>d['verification_type']==t.$1).toList();final d=found.isEmpty?null:found.first;final st=d?['status'] as String?;final label=switch(st){'approved'=>'Aprobado','rejected'=>'Rechazado','needs_information'=>'Requiere corrección','pending'=>'Pendiente',_=>'Sin cargar'};return ListTile(contentPadding:EdgeInsets.zero,title:Text(t.$2+(requiredTypes.contains(t.$1)?' • Obligatorio':'')),subtitle:Text(d==null?label:label+(d['reviewer_note']==null?'':' • '+d['reviewer_note'].toString())),leading:const Icon(Icons.description_outlined),trailing:!editable?const Icon(Icons.lock_outline):busy==t.$1?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)):IconButton(onPressed:()=>upload(t.$1,t.$2),icon:const Icon(Icons.upload_file)));}).toList());}),
    if(error!=null)Text(error!,style:const TextStyle(color:Colors.red)),if(message!=null)Text(message!,style:const TextStyle(color:Colors.green))
  ])));
}