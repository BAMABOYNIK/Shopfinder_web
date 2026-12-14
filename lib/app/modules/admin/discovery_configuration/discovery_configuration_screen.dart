import 'package:shopfinder/app/modules/admin/category_requests/category_requests_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'discovery_configuration_controller.dart';

class DiscoveryConfigurationScreen extends GetView<DiscoveryConfigurationController> {
  const DiscoveryConfigurationScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Discovery Configuration')),
    floatingActionButton: Obx(() => FloatingActionButton.extended(
      onPressed: controller.saving.value ? null : controller.save,
      icon: controller.saving.value ? const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.save),
      label: const Text('Save'),
    )),
    body: Obx(() => ReorderableListView(
      padding: const EdgeInsets.fromLTRB(12,12,12,100),
      onReorder: controller.move,
      header: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children:[
        const CategoryRequestsTile(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Initial products loaded: ${controller.initialProductLoadLimit.value}'),
          subtitle: const Text('Controls the first fetch and each later product batch on the customer discovery page.'),
        ),
        Slider(
          min: 5,
          max: 100,
          divisions: 95,
          value: controller.initialProductLoadLimit.value
              .toDouble()
              .clamp(5.0, 100.0)
              .toDouble(),
          onChanged: controller.setInitialProductLoadLimit,
        ),
        const Divider(),
        SwitchListTile(title: const Text('City reach'), value: controller.city.value, onChanged:(v)=>controller.city.value=v),
        SwitchListTile(title: const Text('State reach'), value: controller.state.value, onChanged:(v)=>controller.state.value=v),
        SwitchListTile(title: const Text('National reach'), value: controller.national.value, onChanged:(v)=>controller.national.value=v),
      ]))),
      children: [for (var i=0;i<controller.sections.length;i++) Card(
        key: ValueKey(controller.sections[i].type.name),
        child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[const Icon(Icons.drag_handle), const SizedBox(width:8), Expanded(child:Text(controller.sections[i].type.name,style:const TextStyle(fontWeight:FontWeight.bold))), Switch(value:controller.sections[i].enabled,onChanged:(v)=>controller.toggle(i,v))]),
          Text('Products shown: ${controller.sections[i].productLimit}'),
          Slider(min:3,max:60,divisions:19,value:controller.sections[i].productLimit.toDouble().clamp(3,60),onChanged:(v)=>controller.setLimit(i,v)),
        ])),
      )],
    )),
  );
}
