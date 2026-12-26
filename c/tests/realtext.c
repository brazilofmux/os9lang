#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
static void bits(void *p, int n)
{
    unsigned char b[8];
    int k;
    memcpy(b, p, n);
#ifdef OS9
    for (k = 0; k < n; k++) printf("%02x", b[k]);
#else
    for (k = n; k--; ) printf("%02x", b[k]);
#endif
    printf(" ");
}
static void pd(double x) { if (x == 0) x = 0 * 0.0; bits(&x, 8); }
static double z(double x) { return x == 0 ? 0 * 0.0 : x; }    /* (we have no -0) */
static void pf(float x) { if (x == 0) x = 0 * 0.0f; bits(&x, 4); }
static void part1(void)
{
    double x; char *e;
    printf("[%.47f]", 2.125); x = strtod("2.125", &e); pd(x); printf("%s\n", e);
    printf("[%g]", 0.0); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%.11f]", 17236492288.0); x = strtod("17236492288.0", &e); pd(x); printf("%s\n", e);
    printf("[%-+22.34G]", 2.0986646109410106e-12); x = strtod("69643589736611844742.12372172247488803725e-249", &e); pd(x); printf("%s\n", e);
    printf("[%.13g]", 70368777732096.0); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%+ .2f]", 116278770276.67043); x = strtod(" +116278770276.670abc", &e); pd(x); printf("%s\n", e);
    printf("[%.7E]", -13.28); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%014.2f]", -30052687054838.668); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[%+G]", 6.7771); x = strtod("89703931696548", &e); pd(x); printf("%s\n", e);
    printf("[% 25.7E]", -140737488355332.0); x = strtod(".1052778564153", &e); pd(x); printf("%s\n", e);
    printf("[%.44E]", -5.0); x = strtod("-5.0", &e); pd(x); printf("%s\n", e);
    printf("[% .2f]", 35.5); x = strtod(" +35.500abc", &e); pd(x); printf("%s\n", e);
    printf("[%012.1f]", -4249417268.388114); x = strtod("94.", &e); pd(x); printf("%s\n", e);
    printf("[%+26.16G]", -4.8604696770056313e-08); x = strtod(" +-0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%#.12g]", 5.960464477553631e-08); x = strtod(" +0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%+ 22f]", 574653549.6963975); x = strtod("914", &e); pd(x); printf("%s\n", e);
    printf("[%f]", 177.18833408790567); x = strtod("177.18833408790567", &e); pd(x); printf("%s\n", e);
    printf("[%+027.24f]", -5.337865879857046e-24); x = strtod("52.", &e); pd(x); printf("%s\n", e);
    printf("[%.0f]", 41664567336972.83); x = strtod("4.16645673369728281e+13", &e); pd(x); printf("%s\n", e);
    printf("[%.2g]", 36.0059); x = strtod("e5", &e); pd(x); printf("%s\n", e);
}
static void part2(void)
{
    double x; char *e;
    printf("[% E]", 0.25); x = strtod("2.50000000e-01", &e); pd(x); printf("%s\n", e);
    printf("[%+#.0e]", 1.4190998687522e-310); x = strtod(" +0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%.41E]", -2e-323); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%#28.48g]", 5.992103725006404e+145); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%12.57e]", -4.353765215277625e+180); x = strtod("8921597655002123", &e); pd(x); printf("%s\n", e);
    printf("[%#.9g]", -2.6322108597826777e-103); x = strtod("-2.6322108597826776958024869610e-103", &e); pd(x); printf("%s\n", e);
    printf("[%-.4f]", 375772520.4045522); x = strtod("13334", &e); pd(x); printf("%s\n", e);
    printf("[%.3e]", -55620956.45430708); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[%#.11E]", 3.875); x = strtod("3.875000000000000000000e+00", &e); pd(x); printf("%s\n", e);
    printf("[%9.2f]", -4.7747); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%g]", -247555082063209.72); x = strtod(" +-247555082063209.719abc", &e); pd(x); printf("%s\n", e);
    printf("[%.51e]", -5.770925616144623e-12); x = strtod("-5.77092561614462302825820e-12", &e); pd(x); printf("%s\n", e);
    printf("[%.54g]", -4.0); x = strtod(" +-4.000abc", &e); pd(x); printf("%s\n", e);
    printf("[% 20f]", 70.0); x = strtod("311832435934271702681.5240156e-300", &e); pd(x); printf("%s\n", e);
    printf("[%.3f]", 274877968384.0); x = strtod("274877968384.0", &e); pd(x); printf("%s\n", e);
    printf("[%E]", -4.0); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[% .33f]", 11.0); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%.0E]", 720362553547298.9); x = strtod("720362553547298.9", &e); pd(x); printf("%s\n", e);
    printf("[%+5.1E]", -2.118747353763528e+213); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[%+.22G]", -1125899908481024.0); x = strtod("-1.125899908481024000000000000e+15", &e); pd(x); printf("%s\n", e);
}
static void part3(void)
{
    double x; char *e;
    printf("[%25.15f]", -3270.3256468740647); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%-.9G]", 2.846507751730343e-14); x = strtod("35.", &e); pd(x); printf("%s\n", e);
    printf("[%020.23e]", 6.991919902785386e+246); x = strtod("6.991919902785386e+246", &e); pd(x); printf("%s\n", e);
    printf("[%-G]", -1.5); x = strtod("0.000429231E-3+", &e); pd(x); printf("%s\n", e);
    printf("[% 028.0g]", 7.105427357602188e-15); x = strtod("0.000270997E-8+", &e); pd(x); printf("%s\n", e);
    printf("[%25.3g]", -26024417.749262583); x = strtod(".673429841476", &e); pd(x); printf("%s\n", e);
    printf("[%.56G]", 2.0); x = strtod(" +2.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%+0.3G]", -6.9355); x = strtod("421827994246305081540078728", &e); pd(x); printf("%s\n", e);
    printf("[%+f]", -9.635924188623162e-18); x = strtod("1071405391066207800059.294198280454352892081721e145", &e); pd(x); printf("%s\n", e);
    printf("[%+1.3e]", -4.919306670737987e-309); x = strtod("-4.919306670737987e-309", &e); pd(x); printf("%s\n", e);
    printf("[%26.13g]", 0.0); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%28.4g]", -0.125); x = strtod("48.", &e); pd(x); printf("%s\n", e);
    printf("[%.37G]", 2.625); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%-26.0g]", 1922945.5935325988); x = strtod(".75510051480", &e); pd(x); printf("%s\n", e);
    printf("[%- .2g]", -2520.8163198210495); x = strtod("0.000512539E-9+", &e); pd(x); printf("%s\n", e);
    printf("[%-.0f]", -61.319526017420614); x = strtod("16.", &e); pd(x); printf("%s\n", e);
    printf("[%+#022.3e]", -3.715285746232947); x = strtod(".721459165749", &e); pd(x); printf("%s\n", e);
    printf("[%.8G]", -1.832979297858306e-18); x = strtod(" +-0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%-011.13e]", 6.610819247551862e-280); x = strtod("6.61081924755e-280", &e); pd(x); printf("%s\n", e);
    printf("[%.0E]", 7.41069373879522e+78); x = strtod("9.", &e); pd(x); printf("%s\n", e);
}
static void part4(void)
{
    double x; char *e;
    printf("[%24g]", 59.3152); x = strtod(".802743095770", &e); pd(x); printf("%s\n", e);
    printf("[%11.6e]", 14.0); x = strtod("14.0", &e); pd(x); printf("%s\n", e);
    printf("[%-0.13G]", -1.9160264753e-314); x = strtod("-1.916026475313912e-314", &e); pd(x); printf("%s\n", e);
    printf("[% .3g]", 37.0); x = strtod(" +37.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%#.45f]", -1.0); x = strtod("13.", &e); pd(x); printf("%s\n", e);
    printf("[% .51g]", 2.498680152217132e-10); x = strtod("43.", &e); pd(x); printf("%s\n", e);
    printf("[%G]", -560682085.1500762); x = strtod("-5.60682085150076150894165039062e+08", &e); pd(x); printf("%s\n", e);
    printf("[%f]", 2.332441502380581e-09); x = strtod(" +0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%#f]", 7054.035803526022); x = strtod("7054.035803526022", &e); pd(x); printf("%s\n", e);
    printf("[%E]", -4.687133049317e-312); x = strtod("2638512837790", &e); pd(x); printf("%s\n", e);
    printf("[%G]", 8.881784199456945e-16); x = strtod("39.", &e); pd(x); printf("%s\n", e);
    printf("[%025E]", 3.0223145490475654e+23); x = strtod("3.02231455e+23", &e); pd(x); printf("%s\n", e);
    printf("[%f]", 83.0); x = strtod("83.0", &e); pd(x); printf("%s\n", e);
    printf("[%.14g]", -412634663.1131439); x = strtod("403870380394670157049.22121000528756532881446e-320", &e); pd(x); printf("%s\n", e);
    printf("[%.14g]", -1.75); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%2.2G]", -3.25); x = strtod("64.", &e); pd(x); printf("%s\n", e);
    printf("[%15.23E]", 2.805492269846902e-12); x = strtod("104360621915532764037.41204584888e188", &e); pd(x); printf("%s\n", e);
    printf("[%10.1G]", -11.0); x = strtod("-1.10000000000000e+01", &e); pd(x); printf("%s\n", e);
    printf("[% 028.1f]", -140760036933632.0); x = strtod("71.", &e); pd(x); printf("%s\n", e);
    printf("[%25.8g]", -1.4800645369951836e-63); x = strtod("-1.4800645369951836e-63", &e); pd(x); printf("%s\n", e);
}
static void part5(void)
{
    double x; char *e;
    printf("[%#e]", 3.8890716940783945e-16); x = strtod(" +0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%1.2G]", -1.0275496411146954e-17); x = strtod(".840302848808", &e); pd(x); printf("%s\n", e);
    printf("[%-G]", -80.9); x = strtod(" +-80.900abc", &e); pd(x); printf("%s\n", e);
    printf("[%+.19g]", 8.598518912532003e-16); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[% 022.59f]", 87.0); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[%.3G]", 2.226054477453831e-08); x = strtod(" +0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%g]", 900796062.5726161); x = strtod("9.01e+08", &e); pd(x); printf("%s\n", e);
    printf("[%24.2g]", 2.659997177405831e-15); x = strtod(".686160329326", &e); pd(x); printf("%s\n", e);
    printf("[%#020.32G]", 86.5905); x = strtod(" +86.591abc", &e); pd(x); printf("%s\n", e);
    printf("[%+#.24G]", -271108489.2222595); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[%1f]", -8.267235809e-314); x = strtod("-8.2672358091755e-314", &e); pd(x); printf("%s\n", e);
    printf("[%7.12e]", 1.2785295520619009e+64); x = strtod(".708528672352", &e); pd(x); printf("%s\n", e);
    printf("[%#.0g]", -14.3136); x = strtod("0.000783040E-10+", &e); pd(x); printf("%s\n", e);
    printf("[%-f]", 35.3); x = strtod("29.", &e); pd(x); printf("%s\n", e);
    printf("[%.9g]", -30.0); x = strtod("-3.0000000e+01", &e); pd(x); printf("%s\n", e);
    printf("[%+20.1g]", -3.288978043560574e-11); x = strtod("5.", &e); pd(x); printf("%s\n", e);
    printf("[%-.8g]", 15.574630709199107); x = strtod("1.5575e+01", &e); pd(x); printf("%s\n", e);
    printf("[%.15g]", -1.8803791469848776e-05); x = strtod("16176144811946696", &e); pd(x); printf("%s\n", e);
    printf("[%26.2g]", 7.10548664990731e-15); x = strtod("7.10548664990730965973497745836e-15", &e); pd(x); printf("%s\n", e);
    printf("[% 0.2g]", -1099511627780.875); x = strtod(".60037209082", &e); pd(x); printf("%s\n", e);
}
static void part6(void)
{
    double x; char *e;
    printf("[%+0.22e]", -5.768937182779354e-05); x = strtod("-5.768937182779354e-05", &e); pd(x); printf("%s\n", e);
    printf("[%-g]", -1.0601112771481597e+17); x = strtod(" +-106011127714815968.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%0f]", 5.0); x = strtod("0.000504214E-0+", &e); pd(x); printf("%s\n", e);
    printf("[%.14f]", -4.875); x = strtod("2070334990016245", &e); pd(x); printf("%s\n", e);
    printf("[%13.3f]", 16.0); x = strtod("38120489111691413734330436355", &e); pd(x); printf("%s\n", e);
    printf("[%-+.22g]", -8.673815903231048e-19); x = strtod(" +-0.000abc", &e); pd(x); printf("%s\n", e);
    printf("[%-#f]", 12.0); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[%.1e]", -334259997909241.5); x = strtod("e5", &e); pd(x); printf("%s\n", e);
    printf("[%027g]", 512.0000000001382); x = strtod("1e", &e); pd(x); printf("%s\n", e);
    printf("[%-+15.0g]", -3.25); x = strtod("5106", &e); pd(x); printf("%s\n", e);
}
static void part7(void)
{
    double x; float g; int n;
    n = sscanf("2.6612249000051687e-110 -806.8843994140625,918 +2864.5x", "%lf%f,%d%4lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("2.6612249000051687e-110 -806.8843994140625,918 +2864.5x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("4.547473509724909e-13 326.0871887207031,47 -3256.18x", "%lf%f,%d%2lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("4.547473509724909e-13 326.0871887207031,47 -3256.18x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("1344677676825.8823 -44.434932708740234,733 +6529.94x", "%lf%f,%d%2lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("1344677676825.8823 -44.434932708740234,733 +6529.94x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-1633143446.978536 -890.2662963867188,26 6759.29x", "%lf%f,%d%5lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-1633143446.978536 -890.2662963867188,26 6759.29x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("1.0968268258496385e-11 425.2226867675781,906 +6293.59x", "%lf%f,%d%7lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("1.0968268258496385e-11 425.2226867675781,906 +6293.59x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("35184373301248.0 -380.9718933105469,556 -8832.91x", "%lf%f,%d%7lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("35184373301248.0 -380.9718933105469,556 -8832.91x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-8796093022208.07 -15.402386665344238,45 +3539.50x", "%lf%f,%d%5lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-8796093022208.07 -15.402386665344238,45 +3539.50x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-0.00011967447630327844 63.12370300292969,549 -2907.57x", "%lf%f,%d%4lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-0.00011967447630327844 63.12370300292969,549 -2907.57x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-0.00010189635913293083 -519.1090698242188,615 +9124.29x", "%lf%f,%d%2lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-0.00010189635913293083 -519.1090698242188,615 +9124.29x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-7.1069269335879855e-12 485.9484558105469,620 +4710.35x", "%lf%f,%d%8lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-7.1069269335879855e-12 485.9484558105469,620 +4710.35x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-2.651626344263902e-227 982.978271484375,883 1129.9x", "%lf%f,%d%1lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-2.651626344263902e-227 982.978271484375,883 1129.9x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-18.0 283.2065734863281,401 +2660.52x", "%lf%f,%d%1lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-18.0 283.2065734863281,401 +2660.52x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-6.08316706e-316 -289.8644104003906,202 +259.30x", "%lf%f,%d%7lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-6.08316706e-316 -289.8644104003906,202 +259.30x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
    n = sscanf("-6853365662187.089 870.1416015625,434 +5296.27x", "%lf%f,%d%4lf", &x, &g, &n, &x); printf("%d ", n); pd(x); pf(g); printf("\n");
    n = sscanf("-6853365662187.089 870.1416015625,434 +5296.27x", "%lf", &x); printf("%d ", n); pd(x); printf("\n");
}
int main(void)
{
    part1();
    part2();
    part3();
    part4();
    part5();
    part6();
    part7();
    return 0;
}
