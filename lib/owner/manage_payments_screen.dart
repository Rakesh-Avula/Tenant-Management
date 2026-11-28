// Example Screen
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ManagePaymentsScreen extends StatelessWidget {
  const ManagePaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to Dashboard',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/owner-dashboard');
            }
          },
        ),
        title: const Text('Manage Payments'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('houses').snapshots(),
        builder: (context, houseSnapshot) {
          if (!houseSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final houses = houseSnapshot.data!.docs;

          return ListView.builder(
            itemCount: houses.length,
            itemBuilder: (context, houseIndex) {
              final house = houses[houseIndex];
              return ExpansionTile(
                title: Text(house['name']),
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('houses')
                        .doc(house.id)
                        .collection('flats')
                        .snapshots(),
                    builder: (context, flatSnapshot) {
                      if (!flatSnapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final flats = flatSnapshot.data!.docs;

                      return Column(
                        children: flats.map((flat) {
                          return ListTile(
                            title: Text('Flat: ${flat['flatNumber']}'),
                            subtitle:
                                Text('Tenant: ${flat['tenantId'] ?? 'N/A'}'),
                            trailing: ElevatedButton.icon(
                              onPressed: () {
                                context.go(
                                    '/request-payment/${house.id}/${flat.id}');
                              },
                              icon: const Icon(Icons.payment),
                              label: const Text('Request Payment'),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
