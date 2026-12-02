// 自动生成，勿手改：字符串 XOR 0x5A 密文表
#ifndef DSB_STRINGS_H
#define DSB_STRINGS_H

#import <Foundation/Foundation.h>

static inline NSString *DSBDecode(const unsigned char *bytes, unsigned int len) {
    char buf[256] = {0};
    for (unsigned int i = 0; i < len && i < sizeof(buf) - 1; i++) buf[i] = (char)(bytes[i] ^ 0x5a);
    return [NSString stringWithUTF8String:buf] ?: @"";
}

static const unsigned char kS0[] = {178,235,220,188,232,195,191,214,223,0};
#define DSBS0 DSBDecode(kS0, 9)
// 3 chars
static const unsigned char kS1[] = {191,215,251,191,245,220,179,240,214,178,245,219,0};
#define DSBS1 DSBDecode(kS1, 12)
// 4 chars
static const unsigned char kS2[] = {178,245,237,178,228,201,191,223,255,191,215,251,191,245,220,178,253,249,179,206,219,0};
#define DSBS2 DSBDecode(kS2, 21)
// 7 chars
static const unsigned char kS3[] = {189,225,253,189,225,247,0};
#define DSBS3 DSBDecode(kS3, 6)
// 2 chars
static const unsigned char kS4[] = {191,215,251,191,245,220,179,206,195,178,245,245,0};
#define DSBS4 DSBDecode(kS4, 12)
// 4 chars
static const unsigned char kS5[] = {62,41,56,5,47,52,54,53,57,49,63,62,5,44,107,0};
#define DSBS5 DSBDecode(kS5, 15)
// 15 chars
static const unsigned char kS6[] = {178,235,220,188,232,195,0};
#define DSBS6 DSBDecode(kS6, 6)
// 2 chars
static const unsigned char kS7[] = {62,53,47,41,50,59,0};
#define DSBS7 DSBDecode(kS7, 6)
// 6 chars
static const unsigned char kS8[] = {104,98,60,60,62,59,106,56,110,60,106,99,98,104,59,63,108,105,60,105,106,56,59,63,59,56,59,108,107,60,56,106,104,110,105,111,104,56,59,109,108,57,56,57,109,107,99,107,105,109,99,62,60,99,59,110,99,104,56,108,60,59,109,62,0};
#define DSBS8 DSBDecode(kS8, 64)
// 64 chars
static const unsigned char kS9[] = {12,51,63,45,25,53,52,46,40,53,54,54,63,40,0};
#define DSBS9 DSBDecode(kS9, 14)
// 14 chars
static const unsigned char kS10[] = {44,51,63,45,30,51,62,27,42,42,63,59,40,96,0};
#define DSBS10 DSBDecode(kS10, 14)
// 14 chars
static const unsigned char kS11[] = {191,224,213,191,210,205,179,218,213,178,253,220,0};
#define DSBS11 DSBDecode(kS11, 12)
// 4 chars
static const unsigned char kS12[] = {188,247,225,190,224,251,178,253,216,188,210,194,0};
#define DSBS12 DSBDecode(kS12, 12)
// 4 chars
static const unsigned char kS13[] = {191,254,253,191,212,223,191,208,197,178,217,231,0};
#define DSBS13 DSBDecode(kS13, 12)
// 4 chars
static const unsigned char kS14[] = {178,245,225,191,213,204,178,229,193,189,242,209,0};
#define DSBS14 DSBDecode(kS14, 12)
// 4 chars

#endif
