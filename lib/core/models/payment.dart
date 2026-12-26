/// Backend `PaymentProvider`: who takes the money.
enum PaymentMethod {
  stripe('STRIPE'),
  iyzico('IYZICO');

  const PaymentMethod(this.apiName);

  final String apiName;
}
