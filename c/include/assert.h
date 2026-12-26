#undef assert
#ifdef NDEBUG
#define assert(x) ((void)0)
#else
void _assert(char *text, char *file, int line);
#define assert(x) ((x) ? (void)0 : _assert(#x, __FILE__, __LINE__))
#endif
